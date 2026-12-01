import SwiftUI

public struct TasksView: View {
    @EnvironmentObject var appState: AppState
    @State private var newTaskTitle: String = ""
    @FocusState private var isInputFocused: Bool
    @State private var editingTaskId: UUID?
    @State private var editingTitle: String = ""

    // Feedback & Scrollbar Bounce State
    @State private var showAddedFeedback: Bool = false
    @State private var addedBelowHint: Bool = false
    @State private var feedbackWorkItem: DispatchWorkItem?
    @State private var scrollbarBounceOffset: CGFloat = 0
    @State private var isScrollbarHighlighted: Bool = false

    public init() {}

    public var body: some View {
        let palette = ThemePalette.palette(for: appState.theme)

        ZStack(alignment: .trailing) {
            VStack(spacing: 0) {
                // Persistent Inline Prompt Row pinned at the TOP
                HStack(spacing: 8) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .stroke(showAddedFeedback ? NotchTheme.orange : palette.placeholderColor, lineWidth: showAddedFeedback ? 1.5 : 1.2)
                            .frame(width: 16, height: 16)

                        if showAddedFeedback {
                            Image(systemName: "checkmark")
                                .font(.system(size: 8.5, weight: .bold))
                                .foregroundColor(NotchTheme.orange)
                                .transition(.scale.combined(with: .opacity))
                        }
                    }
                    .frame(width: 24, height: 24)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        isInputFocused = true
                    }

                    ZStack(alignment: .leading) {
                        if newTaskTitle.isEmpty {
                            Text("Press “Enter ↵“ to add more task")
                                .font(.system(size: 14, weight: .regular))
                                .foregroundColor(palette.placeholderColor)
                                .allowsHitTesting(false)
                        }

                        TextField("", text: $newTaskTitle)
                            .textFieldStyle(.plain)
                            .font(.system(size: 14, weight: .regular))
                            .foregroundColor(palette.textPrimary)
                            .focused($isInputFocused)
                            .onSubmit {
                                addNewTask()
                            }
                    }

                    Spacer(minLength: 4)

                    // Inline confirmation feedback pill right beside the input
                    if showAddedFeedback {
                        HStack(spacing: 4) {
                            Image(systemName: addedBelowHint ? "arrow.down.circle.fill" : "checkmark.circle.fill")
                                .font(.system(size: 10.5, weight: .semibold))
                            Text(addedBelowHint ? "Added below" : "Added")
                                .font(.system(size: 11, weight: .medium))
                        }
                        .foregroundColor(NotchTheme.orange)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(
                            Capsule()
                                .fill(NotchTheme.orange.opacity(0.14))
                        )
                        .transition(.scale(scale: 0.85).combined(with: .opacity))
                    }
                }
                .padding(.vertical, 4)
                .padding(.horizontal, 16)
                .contentShape(Rectangle())
                .onTapGesture {
                    isInputFocused = true
                }

                Divider()
                    .background(palette.divider)
                    .padding(.horizontal, 16)

                ScrollView(.vertical, showsIndicators: true) {
                    LazyVStack(spacing: 0) {
                        ForEach(appState.tasks) { task in
                            taskRow(task, palette: palette)
                                .id(task.id)

                            Divider()
                                .background(palette.divider)
                                .padding(.horizontal, 16)
                        }
                    }
                }
                .scrollIndicators(.visible)

                Spacer(minLength: 0)
            }

            // Slim Right-Edge Scroll Indicator with Downward Bounce Motion when list > 4
            if appState.tasks.count > 2 {
                Capsule()
                    .fill(
                        isScrollbarHighlighted
                            ? NotchTheme.orange
                            : (palette.isLight ? Color.black.opacity(0.25) : Color.white.opacity(0.35))
                    )
                    .frame(width: isScrollbarHighlighted ? 4.5 : 3.5, height: 60)
                    .offset(y: scrollbarBounceOffset)
                    .padding(.trailing, 4)
                    .allowsHitTesting(false)
            }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                isInputFocused = true
            }
        }
    }

    @ViewBuilder
    private func taskRow(_ task: TaskItem, palette: ThemePalette) -> some View {
        HStack(spacing: 8) {
            ZStack {
                if task.isCompleted {
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .stroke(palette.textSecondary, lineWidth: 1.5)
                        .frame(width: 16, height: 16)

                    Image(systemName: "checkmark")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(palette.textSecondary)
                } else {
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .stroke(palette.textPrimary, lineWidth: 1.5)
                        .frame(width: 16, height: 16)
                }
            }
            .frame(width: 24, height: 24)
            .contentShape(Rectangle())
            .onTapGesture {
                withAnimation(.easeInOut(duration: 0.15)) {
                    appState.toggleTask(task)
                }
            }

            if editingTaskId == task.id {
                TextField("Task title", text: $editingTitle)
                    .textFieldStyle(.plain)
                    .font(.system(size: 14, weight: .regular))
                    .foregroundColor(palette.textPrimary)
                    .onSubmit {
                        appState.updateTaskTitle(task, newTitle: editingTitle)
                        editingTaskId = nil
                    }
            } else {
                Text(task.title)
                    .font(.system(size: 14, weight: .regular))
                    .foregroundColor(task.isCompleted ? palette.textSecondary : palette.textPrimary)
                    .strikethrough(task.isCompleted, color: palette.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        withAnimation(.easeInOut(duration: 0.15)) {
                            appState.toggleTask(task)
                        }
                    }
            }

            Spacer()

            ZStack {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundColor(palette.textTertiary)
            }
            .frame(width: 22, height: 22)
            .contentShape(Rectangle())
            .opacity(0.6)
            .onTapGesture {
                withAnimation {
                    appState.deleteTask(task)
                }
            }
        }
        .padding(.vertical, 3)
        .padding(.horizontal, 16)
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

    private func addNewTask() {
        let trimmed = newTaskTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        appState.addTask(title: trimmed)
        newTaskTitle = ""
        isInputFocused = true

        let hasOverflow = appState.tasks.count > 4
        triggerAddedFeedback(movedToBottom: hasOverflow)

        if hasOverflow {
            triggerScrollbarBounce()
        }
    }

    private func triggerAddedFeedback(movedToBottom: Bool) {
        feedbackWorkItem?.cancel()
        addedBelowHint = movedToBottom
        withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
            showAddedFeedback = true
        }

        let workItem = DispatchWorkItem {
            withAnimation(.easeOut(duration: 0.25)) {
                showAddedFeedback = false
            }
        }
        feedbackWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.35, execute: workItem)
    }

    private func triggerScrollbarBounce() {
        // Phase 1: Nudge scrollbar thumb downward & illuminate orange (no list scrolling)
        withAnimation(.easeOut(duration: 0.14)) {
            scrollbarBounceOffset = 22
            isScrollbarHighlighted = true
        }

        // Phase 2: Elastic spring bounce back up to resting position
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
            withAnimation(.spring(response: 0.36, dampingFraction: 0.42)) {
                scrollbarBounceOffset = 0
            }
        }

        // Phase 3: Smoothly fade orange highlight back to neutral scrollbar tint
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
            withAnimation(.easeOut(duration: 0.28)) {
                isScrollbarHighlighted = false
            }
        }
    }
}
