import SwiftUI
import AppKit

private struct TasksScrollOffsetKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

private struct TasksContentHeightKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

private struct TaskRowHeightKey: PreferenceKey {
    static var defaultValue: [UUID: CGFloat] = [:]
    static func reduce(value: inout [UUID: CGFloat], nextValue: () -> [UUID: CGFloat]) {
        value.merge(nextValue(), uniquingKeysWith: { _, new in new })
    }
}

public struct TasksView: View {
    @EnvironmentObject var appState: AppState
    @State private var newTaskTitle: String = ""
    @FocusState private var isInputFocused: Bool
    @State private var editingTaskId: UUID?
    @State private var editingTitle: String = ""

    // Hover & Drag Reorder State
    @State private var hoveredDeleteId: UUID?
    @State private var hoveredHandleId: UUID?
    @State private var draggingTaskId: UUID?
    @State private var dragOffsetY: CGFloat = 0
    @State private var rowHeights: [UUID: CGFloat] = [:]

    // Scrollbar & Feedback State
    @State private var scrollOffset: CGFloat = 0
    @State private var contentHeight: CGFloat = 0
    @State private var viewportHeight: CGFloat = 1
    @State private var showAddedFeedback: Bool = false
    @State private var feedbackWorkItem: DispatchWorkItem?

    public init() {}

    public var body: some View {
        let palette = ThemePalette.palette(for: appState.theme)

        ZStack(alignment: .topTrailing) {
            // Scrollable Content Area (Input pinned at top, tasks below, matching Figma Content 75:3580)
            VStack(spacing: 0) {
                inputRow(palette: palette)

                GeometryReader { viewportGeo in
                    ScrollView(.vertical, showsIndicators: false) {
                        LazyVStack(spacing: 0) {
                            ForEach(appState.tasks) { task in
                                taskRow(task, palette: palette)
                                    .id(task.id)
                                    .background(
                                        GeometryReader { rowGeo in
                                            Color.clear.preference(
                                                key: TaskRowHeightKey.self,
                                                value: [task.id: rowGeo.size.height]
                                            )
                                        }
                                    )
                            }
                        }
                        .background(
                            GeometryReader { contentGeo in
                                Color.clear
                                    .preference(
                                        key: TasksScrollOffsetKey.self,
                                        value: -contentGeo.frame(in: .named("tasksScroll")).minY
                                    )
                                    .preference(
                                        key: TasksContentHeightKey.self,
                                        value: contentGeo.size.height
                                    )
                            }
                        )
                    }
                    .contentShape(Rectangle())
                    .coordinateSpace(name: "tasksScroll")
                    .onAppear {
                        viewportHeight = max(1, viewportGeo.size.height)
                    }
                    .onChange(of: viewportGeo.size.height) { newHeight in
                        if abs(viewportHeight - newHeight) > 0.5 {
                            viewportHeight = max(1, newHeight)
                        }
                    }
                    .onPreferenceChange(TasksScrollOffsetKey.self) { value in
                        if abs(scrollOffset - value) > 0.5 {
                            scrollOffset = value
                        }
                    }
                    .onPreferenceChange(TasksContentHeightKey.self) { value in
                        if abs(contentHeight - value) > 0.5 {
                            contentHeight = value
                        }
                    }
                    .onPreferenceChange(TaskRowHeightKey.self) { heights in
                        rowHeights = heights
                    }
                }
            }
            .padding(.leading, 8)
            .padding(.trailing, 14)

            // Custom Figma Scrollbar (6pt track #262626 + 6pt thumb #6D6D6D at right edge)
            if shouldShowScrollbar {
                scrollbarOverlay(palette: palette)
                    .padding(.trailing, 5)
                    .padding(.top, 8)
                    .padding(.bottom, 16)
                    .allowsHitTesting(false)
            }
        }
        .padding(.top, appState.activeTopInset)
        .padding(.bottom, 8)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                isInputFocused = true
            }
        }
        .onChange(of: appState.isPanelOpen) { isOpen in
            if !isOpen {
                resetTransientActivity()
            }
        }
    }

    private func resetTransientActivity() {
        isInputFocused = false
        editingTaskId = nil
        editingTitle = ""
        draggingTaskId = nil
        dragOffsetY = 0
        hoveredDeleteId = nil
        hoveredHandleId = nil
        feedbackWorkItem?.cancel()
        feedbackWorkItem = nil
        showAddedFeedback = false
        NSCursor.arrow.set()
    }

    private var shouldShowScrollbar: Bool {
        contentHeight > viewportHeight + 2
    }

    // MARK: - Top Input Row (Figma 75:3876)
    @ViewBuilder
    private func inputRow(palette: ThemePalette) -> some View {
        HStack(alignment: .center, spacing: 0) {
            // Invisible 20x20 handle spacer so checkbox aligns vertically with task rows
            Color.clear
                .frame(width: 20, height: 20)

            HStack(alignment: .center, spacing: 8) {
                TasklyIcon(
                    "Controls/checkbox-input",
                    fallback: "square",
                    size: 20,
                    isTemplate: palette.isLight,
                    preserveIntrinsicSize: true
                )
                .foregroundColor(palette.iconMuted)
                .padding(.vertical, 1)
                .contentShape(Rectangle())
                .onTapGesture {
                    isInputFocused = true
                }

                ZStack(alignment: .leading) {
                    if newTaskTitle.isEmpty {
                        Text("Press “Enter ↵” to add more task")
                            .font(.system(size: 15, weight: .regular))
                            .foregroundColor(palette.placeholderColor)
                            .allowsHitTesting(false)
                    }

                    TextField("", text: $newTaskTitle)
                        .textFieldStyle(.plain)
                        .font(.system(size: 15, weight: .regular))
                        .foregroundColor(palette.textPrimary)
                        .tint(palette.isSignatureTheme ? palette.accent : NotchTheme.iris)
                        .accentColor(palette.isSignatureTheme ? palette.accent : NotchTheme.iris)
                        .focused($isInputFocused)
                        .onSubmit {
                            addNewTask()
                        }
                }

                if showAddedFeedback {
                    Text("Task added")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(palette.accent)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(
                            Capsule()
                                .fill(palette.accent.opacity(0.14))
                        )
                        .transition(.opacity)
                }
            }
        }
        .padding(.trailing, 6)
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .onTapGesture {
            isInputFocused = true
        }
    }

    // MARK: - Task Row (Figma 75:4068 / 75:4102 / 75:4120)
    @ViewBuilder
    private func taskRow(_ task: TaskItem, palette: ThemePalette) -> some View {
        let isDragging = (draggingTaskId == task.id)

        HStack(alignment: .top, spacing: 0) {
            // Leading Drag Handle (20x20)
            TasklyIcon(
                "Controls/handle",
                fallback: "line.3.horizontal",
                size: 20,
                isTemplate: true,
                preserveIntrinsicSize: true
            )
            .foregroundColor(isDragging || hoveredHandleId == task.id ? palette.textPrimary : palette.iconMuted)
            .padding(.vertical, 1)
            .contentShape(Rectangle())
            .onHover { hovering in
                hoveredHandleId = hovering ? task.id : (hoveredHandleId == task.id ? nil : hoveredHandleId)
                if hovering {
                    NSCursor.openHand.set()
                } else {
                    NSCursor.arrow.set()
                }
            }
            .onDisappear {
                if hoveredHandleId == task.id {
                    hoveredHandleId = nil
                    NSCursor.arrow.set()
                }
            }
            .gesture(
                DragGesture(minimumDistance: 2)
                    .onChanged { value in
                        if draggingTaskId != task.id {
                            draggingTaskId = task.id
                        }
                        dragOffsetY = value.translation.height
                        reorderIfNeeded(for: task)
                    }
                    .onEnded { _ in
                        withAnimation(.spring(response: 0.22, dampingFraction: 0.85)) {
                            draggingTaskId = nil
                            dragOffsetY = 0
                        }
                    }
            )

            // Main Row Body + Bottom Divider (border sits under checkbox..close, not under handle)
            VStack(spacing: 0) {
                HStack(alignment: .top, spacing: 8) {
                    // Checkbox (20x20)
                    Button {
                        withAnimation(.easeInOut(duration: 0.15)) {
                            appState.toggleTask(task)
                        }
                    } label: {
                        Group {
                            if task.isCompleted {
                                TasklyIcon(
                                    "Controls/checkbox-on",
                                    fallback: "checkmark.square",
                                    size: 20,
                                    isTemplate: palette.isLight,
                                    preserveIntrinsicSize: true
                                )
                                .foregroundColor(palette.iconMuted)
                            } else {
                                TasklyIcon(
                                    "Controls/checkbox-off",
                                    fallback: "square",
                                    size: 20,
                                    isTemplate: true,
                                    preserveIntrinsicSize: true
                                )
                                .foregroundColor(palette.textPrimary)
                            }
                        }
                        .padding(.vertical, 1)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(task.isCompleted ? "Mark incomplete" : "Mark complete")

                    // Task Title / Inline Edit
                    if editingTaskId == task.id {
                        TextField("Task title", text: $editingTitle)
                            .textFieldStyle(.plain)
                            .font(.system(size: 15, weight: .regular))
                            .foregroundColor(palette.textPrimary)
                            .tint(NotchTheme.iris)
                            .accentColor(NotchTheme.iris)
                            .onSubmit {
                                appState.updateTaskTitle(task, newTitle: editingTitle)
                                editingTaskId = nil
                            }
                    } else {
                        Text(task.title)
                            .font(.system(size: 15, weight: .regular))
                            .lineSpacing(3.5)
                            .foregroundColor(task.isCompleted ? palette.completedTextColor : palette.textPrimary)
                            .strikethrough(task.isCompleted, color: palette.completedTextColor)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .fixedSize(horizontal: false, vertical: true)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                withAnimation(.easeInOut(duration: 0.15)) {
                                    appState.toggleTask(task)
                                }
                            }
                    }

                    // Trailing Delete Button (20x20)
                    Button {
                        withAnimation(.easeInOut(duration: 0.15)) {
                            appState.deleteTask(task)
                        }
                    } label: {
                        TasklyIcon(
                            "Controls/close",
                            fallback: "xmark",
                            size: 20,
                            isTemplate: true,
                            preserveIntrinsicSize: true
                        )
                        .foregroundColor(hoveredDeleteId == task.id ? palette.textPrimary : palette.iconMuted)
                        .padding(.vertical, 1)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .onHover { hovering in
                        hoveredDeleteId = hovering ? task.id : (hoveredDeleteId == task.id ? nil : hoveredDeleteId)
                    }
                    .accessibilityLabel("Delete task")
                }
                .padding(.bottom, 6)

                Rectangle()
                    .fill(palette.divider)
                    .frame(height: 1)
            }
        }
        .padding(.trailing, 6)
        .padding(.top, 4)
        .background(
            isDragging
                ? palette.panelBackground.opacity(0.92)
                : Color.clear
        )
        .offset(y: isDragging ? dragOffsetY : 0)
        .zIndex(isDragging ? 2 : 0)
        .contextMenu {
            Button("Mark as \(task.isCompleted ? "Incomplete" : "Complete")") {
                appState.toggleTask(task)
            }
            Button("Edit Title") {
                editingTaskId = task.id
                editingTitle = task.title
            }
            Button("Delete Task", role: .destructive) {
                appState.deleteTask(task)
            }
            if appState.tasks.contains(where: { $0.isCompleted }) {
                Divider()
                Button("Clear Completed Tasks") {
                    appState.clearCompletedTasks()
                }
            }
        }
    }

    // MARK: - Custom Scrollbar (Figma 75:3592 & 75:3593)
    @ViewBuilder
    private func scrollbarOverlay(palette: ThemePalette) -> some View {
        GeometryReader { geo in
            let trackHeight = max(48, geo.size.height)
            let hasOverflow = contentHeight > viewportHeight + 2
            let visibleRatio = hasOverflow
                ? min(0.84, max(0.24, viewportHeight / max(1, contentHeight)))
                : 0.82
            let thumbHeight = max(26, trackHeight * visibleRatio)
            let maxScroll = max(1, contentHeight - viewportHeight)
            let scrollProgress = hasOverflow ? min(1, max(0, scrollOffset / maxScroll)) : 0
            let maxThumbOffset = max(0, trackHeight - thumbHeight)
            let clampedThumbOffset = min(maxThumbOffset, max(0, scrollProgress * maxThumbOffset))

            ZStack(alignment: .top) {
                Capsule()
                    .fill(palette.scrollbarTrack)
                    .frame(width: 6, height: trackHeight)

                Capsule()
                    .fill(palette.scrollbarThumb)
                    .frame(width: 6, height: thumbHeight)
                    .offset(y: clampedThumbOffset)
            }
        }
        .frame(width: 6)
    }

    // MARK: - Drag Reorder Helper
    private func reorderIfNeeded(for task: TaskItem) {
        guard let currentIndex = appState.tasks.firstIndex(where: { $0.id == task.id }) else { return }
        let currentHeight = rowHeights[task.id] ?? 36
        let threshold = max(18, currentHeight * 0.55)

        if dragOffsetY > threshold, currentIndex + 1 < appState.tasks.count {
            let nextHeight = rowHeights[appState.tasks[currentIndex + 1].id] ?? currentHeight
            withAnimation(.spring(response: 0.2, dampingFraction: 0.85)) {
                appState.moveTasks(from: IndexSet(integer: currentIndex), to: currentIndex + 2)
                dragOffsetY -= nextHeight
            }
        } else if dragOffsetY < -threshold, currentIndex > 0 {
            let prevHeight = rowHeights[appState.tasks[currentIndex - 1].id] ?? currentHeight
            withAnimation(.spring(response: 0.2, dampingFraction: 0.85)) {
                appState.moveTasks(from: IndexSet(integer: currentIndex), to: currentIndex - 1)
                dragOffsetY += prevHeight
            }
        }
    }

    // MARK: - Add Task & Feedback
    private func addNewTask() {
        let trimmed = newTaskTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        withAnimation(.easeInOut(duration: 0.16)) {
            appState.addTask(title: trimmed)
        }
        newTaskTitle = ""
        isInputFocused = true
        triggerAddedFeedback()
    }

    private func triggerAddedFeedback() {
        feedbackWorkItem?.cancel()
        withAnimation(.easeInOut(duration: 0.16)) {
            showAddedFeedback = true
        }

        let workItem = DispatchWorkItem {
            withAnimation(.easeOut(duration: 0.22)) {
                showAddedFeedback = false
            }
        }
        feedbackWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2, execute: workItem)
    }
}
