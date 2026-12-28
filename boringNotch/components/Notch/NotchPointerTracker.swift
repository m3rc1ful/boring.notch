//
//  NotchPointerTracker.swift
//  boringNotch
//
//  Keeps the closed notch from getting in the way of the menu bar.
//

import AppKit
import Combine
import Defaults
import SwiftUI

/// Where the pointer is relative to the closed notch and the menu bar.
/// All rects are in AppKit screen coordinates (origin at the bottom left).
enum NotchPointerZone: Equatable {
    /// In the menu bar, beside the physical notch.
    case menuBar
    /// Over the part of the closed notch that is drawn on screen.
    case notch
    case elsewhere

    static func zone(
        for point: CGPoint,
        screenFrame: CGRect,
        menuBarHeight: CGFloat,
        coreNotchWidth: CGFloat,
        visibleNotch: CGRect,
        yieldsToMenuBar: Bool
    ) -> NotchPointerZone {
        // CGRect.contains excludes maxY, but the pointer reports exactly maxY at the top edge.
        func contains(_ rect: CGRect) -> Bool {
            point.x >= rect.minX && point.x <= rect.maxX && point.y >= rect.minY && point.y <= rect.maxY
        }

        guard contains(screenFrame) else { return .elsewhere }

        let isInMenuBar = point.y >= screenFrame.maxY - menuBarHeight
        let isBesideCoreNotch = abs(point.x - screenFrame.midX) > coreNotchWidth / 2
        if yieldsToMenuBar && isInMenuBar && isBesideCoreNotch {
            return .menuBar
        }

        return contains(visibleNotch) ? .notch : .elsewhere
    }
}

/// Follows the pointer for one notch window.
///
/// The window always has the size of the open notch and sits above the menu bar, so while the
/// notch is closed it must only take mouse events over the part that is actually visible.
/// While the pointer is in the menu bar, the closed notch also shrinks to the physical notch,
/// which uncovers the menu bar items next to it.
@MainActor
final class NotchPointerTracker {
    private weak var window: NSWindow?
    private weak var viewModel: BoringViewModel?
    private var monitors: [Any] = []
    private var cancellables: Set<AnyCancellable> = []
    private var restoreTask: Task<Void, Never>?
    private var dragEndTask: Task<Void, Never>?
    private var isDragging = false

    /// How long the closed notch stays small after the pointer leaves the menu bar.
    private let restoreDelay: Duration = .milliseconds(400)
    /// Lets a drop reach the window before it stops taking mouse events.
    private let dragEndDelay: Duration = .milliseconds(500)

    init(window: NSWindow, viewModel: BoringViewModel) {
        self.window = window
        self.viewModel = viewModel

        let mask: NSEvent.EventTypeMask = [.mouseMoved, .leftMouseDragged, .leftMouseUp]
        // Global monitors see events going to other apps, local monitors those going to this one.
        if let monitor = NSEvent.addGlobalMonitorForEvents(matching: mask, handler: { [weak self] event in
            let type = event.type
            MainActor.assumeIsolated { self?.handle(type) }
        }) {
            monitors.append(monitor)
        }
        if let monitor = NSEvent.addLocalMonitorForEvents(matching: mask, handler: { [weak self] event in
            let type = event.type
            MainActor.assumeIsolated { self?.handle(type) }
            return event
        }) {
            monitors.append(monitor)
        }

        viewModel.onVisibleNotchFrameChange = { [weak self] in
            self?.update()
        }

        // @Published emits before the value is stored, so read it on the next pass.
        viewModel.$notchState
            .removeDuplicates()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.update() }
            .store(in: &cancellables)

        Defaults.publisher(.yieldToMenuBar)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.update() }
            .store(in: &cancellables)
    }

    func stop() {
        monitors.forEach { NSEvent.removeMonitor($0) }
        monitors.removeAll()
        cancellables.removeAll()
        restoreTask?.cancel()
        dragEndTask?.cancel()
        viewModel?.onVisibleNotchFrameChange = nil
        viewModel?.isYieldingToMenuBar = false
    }

    private func handle(_ type: NSEvent.EventType) {
        if type == .leftMouseDragged {
            dragEndTask?.cancel()
            dragEndTask = nil
            isDragging = true
        } else if isDragging && dragEndTask == nil {
            dragEndTask = Task { [weak self, dragEndDelay] in
                try? await Task.sleep(for: dragEndDelay)
                guard let self, !Task.isCancelled else { return }
                self.dragEndTask = nil
                self.isDragging = false
                self.update()
            }
        }
        update()
    }

    private func update() {
        guard let window, let viewModel, let zone = currentZone() else { return }

        // During a drag, keep the notch as it is and let the whole window accept drops.
        if isDragging {
            window.ignoresMouseEvents = false
            return
        }

        setYielding(zone == .menuBar, on: viewModel)

        if viewModel.notchState == .open || zone == .notch {
            window.ignoresMouseEvents = false
        } else if !window.ignoresMouseEvents {
            // Wait one pass so the event that left the notch still reaches SwiftUI.
            DispatchQueue.main.async { [weak self] in
                self?.ignoreMouseEventsIfOutside()
            }
        }
    }

    private func ignoreMouseEventsIfOutside() {
        guard let window, let viewModel, let zone = currentZone(),
              !isDragging, viewModel.notchState == .closed, zone != .notch
        else { return }
        window.ignoresMouseEvents = true
        // The window can no longer report the exit itself.
        viewModel.pointerDidLeaveClosedNotch.send()
    }

    private func setYielding(_ yielding: Bool, on viewModel: BoringViewModel) {
        if yielding {
            restoreTask?.cancel()
            restoreTask = nil
            if !viewModel.isYieldingToMenuBar {
                viewModel.isYieldingToMenuBar = true
            }
        } else if viewModel.isYieldingToMenuBar && restoreTask == nil {
            restoreTask = Task { [weak self, restoreDelay] in
                try? await Task.sleep(for: restoreDelay)
                guard let self, !Task.isCancelled else { return }
                self.restoreTask = nil
                self.viewModel?.isYieldingToMenuBar = false
            }
        }
    }

    private func currentZone() -> NotchPointerZone? {
        guard let window, let viewModel, let screen = window.screen else { return nil }

        // SwiftUI reports the frame from the window's top left corner.
        let frame = viewModel.visibleNotchFrame
        let visibleNotch = CGRect(
            x: window.frame.minX + frame.minX,
            y: window.frame.maxY - frame.maxY,
            width: frame.width,
            height: frame.height
        )

        // The visible frame has no menu bar in full screen, so fall back to the notch height.
        let menuBarHeight = max(
            screen.frame.maxY - screen.visibleFrame.maxY,
            screen.safeAreaInsets.top,
            viewModel.effectiveClosedNotchHeight
        )

        return .zone(
            for: NSEvent.mouseLocation,
            screenFrame: screen.frame,
            menuBarHeight: menuBarHeight,
            coreNotchWidth: viewModel.closedNotchSize.width,
            visibleNotch: visibleNotch,
            yieldsToMenuBar: Defaults[.yieldToMenuBar]
        )
    }
}

/// Connects the drawn notch to its `NotchPointerTracker`.
struct NotchPointerReporting: ViewModifier {
    let vm: BoringViewModel
    let onPointerLeave: () -> Void

    func body(content: Content) -> some View {
        content
            .onGeometryChange(for: CGRect.self) { proxy in
                proxy.frame(in: .global)
            } action: { frame in
                vm.visibleNotchFrame = frame
            }
            .onReceive(vm.pointerDidLeaveClosedNotch) {
                if vm.notchState == .closed { onPointerLeave() }
            }
    }
}
