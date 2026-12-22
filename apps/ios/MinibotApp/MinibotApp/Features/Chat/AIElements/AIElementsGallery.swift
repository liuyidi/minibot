import SwiftUI

/// Visual catalog of AI Elements chatbot ports (SwiftUI).
struct AIElementsGallery: View {
    @Environment(\.brand) private var brand

    @State private var draft = ""
    @State private var reasoningOpen = true
    @State private var chainOpen = true
    @State private var toolOpen = true
    @State private var taskOpen = true
    @State private var planOpen = true
    @State private var sourcesOpen = true
    @State private var contextOpen = true
    @State private var queueOpen = true
    @State private var confirmState: AEConfirmationState = .approvalRequested
    @State private var selectedOption = 0
    @State private var modelId = "gpt-4.1"
    @State private var branchIndex = 0
    @State private var pending: [ChatAttachment] = [
        .file(filename: "notes.pdf", mediaType: "application/pdf"),
        .file(filename: "shot.jpg", mediaType: "image/jpeg"),
    ]

    private let models: [AEModelOption] = [
        .init(id: "gpt-4.1", name: "GPT-4.1", provider: "OpenAI", systemImage: "sparkles"),
        .init(id: "o3", name: "o3", provider: "OpenAI", systemImage: "brain"),
        .init(id: "claude-sonnet", name: "Claude Sonnet", provider: "Anthropic", systemImage: "leaf"),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                intro

                section("Attachments") {
                    Attachments(variant: .inline) {
                        ForEach(pending) { item in
                            AttachmentChip(data: item, onRemove: {
                                pending.removeAll { $0.id == item.id }
                            })
                        }
                    }
                }

                section("Conversation / Message") {
                    AEConversation {
                        AEConversationContent {
                            AEMessage(from: .user) {
                                AEMessageContent(role: .user) {
                                    Text("帮我总结一下这份设计稿")
                                }
                            }
                            AECheckpoint {
                                AECheckpointIcon()
                                AECheckpointTrigger {}
                            }
                            AEMessage(from: .assistant) {
                                AEMessageContent(role: .assistant) {
                                    AEMessageResponse(text: """
                                    可以。先看布局层级，再核对组件状态。

                                    ### 检查清单
                                    1. 间距与对齐
                                    2. 组件状态（`hover` / `active`）
                                    3. 暗色对比度

                                    ```swift
                                    Markdown(text)
                                      .markdownTheme(.gitHub)
                                    ```
                                    """)
                                }
                                AEMessageActions {
                                    AEMessageAction(systemImage: "doc.on.doc", label: "Copy") {}
                                    AEMessageAction(systemImage: "arrow.clockwise", label: "Retry") {}
                                }
                                AEMessageBranch(index: $branchIndex, count: 2)
                            }
                        }
                    }
                    .frame(minHeight: 180)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(brand.border, lineWidth: 0.5)
                    )
                }

                section("Reasoning") {
                    AEReasoning(isOpen: $reasoningOpen, isStreaming: false) {
                        AEReasoningTrigger(isOpen: $reasoningOpen, title: "Thinking", isStreaming: false)
                        AEReasoningContent(
                            text: "先确认用户目标，再拆成可读的步骤。",
                            isOpen: reasoningOpen
                        )
                    }
                }

                section("Chain of Thought") {
                    AEChainOfThought(isOpen: $chainOpen) {
                        AEChainOfThoughtHeader(isOpen: $chainOpen)
                        AEChainOfThoughtContent(isOpen: chainOpen) {
                            AEChainOfThoughtStep(label: "Parse request", status: .complete)
                            AEChainOfThoughtStep(label: "Search docs", description: "ai-sdk.dev", status: .active)
                            AEChainOfThoughtSearchResults {
                                AEChainOfThoughtSearchResult(title: "Message")
                                AEChainOfThoughtSearchResult(title: "Prompt Input")
                            }
                            AEChainOfThoughtStep(label: "Draft answer", status: .pending)
                        }
                    }
                }

                section("Tool / Task / Plan") {
                    AETool(isOpen: $toolOpen) {
                        AEToolHeader(isOpen: $toolOpen, name: "read_file", status: .completed)
                        AEToolContent(isOpen: toolOpen) {
                            AEToolInput(json: "{ \"path\": \"ChatView.swift\" }")
                            AEToolOutput(text: "316 lines")
                        }
                    }
                    AETask(isOpen: $taskOpen) {
                        AETaskTrigger(isOpen: $taskOpen, title: "Implement gallery", completed: 2, total: 4)
                        AETaskContent(isOpen: taskOpen) {
                            AETaskItem(title: "Port Message", status: .completed)
                            AETaskItem(title: "Port Tool", status: .completed)
                            AETaskItem(title: "Wire ChatView", status: .inProgress)
                            AETaskItemFile(name: "AIElementsGallery.swift")
                            AETaskItem(title: "Polish visuals", status: .pending)
                        }
                    }
                    AEPlan(isOpen: $planOpen) {
                        HStack {
                            AEPlanHeader {
                                VStack(alignment: .leading, spacing: 4) {
                                    AEPlanTitle(text: "Migration plan")
                                    AEPlanDescription(text: "SwiftUI ports of AI Elements chatbot kit.")
                                }
                            }
                            Spacer()
                            AEPlanTrigger(isOpen: $planOpen)
                        }
                        AEPlanContent(isOpen: planOpen) {
                            Text("1. Components\n2. Gallery\n3. Chat integration")
                                .font(.system(size: 13))
                                .foregroundStyle(brand.textSecondary)
                        }
                    }
                }

                section("Confirmation") {
                    AEConfirmation(state: confirmState) {
                        AEConfirmationTitle(text: "Run shell command?")
                        AEConfirmationRequest(text: "ls -la Apps/ios")
                        if confirmState == .approvalRequested {
                            AEConfirmationActions {
                                AEConfirmationAction(title: "Reject", destructive: true) {
                                    confirmState = .outputDenied
                                }
                                AEConfirmationAction(title: "Approve") {
                                    confirmState = .outputAvailable
                                }
                            }
                        } else if confirmState == .outputDenied {
                            AEConfirmationRejected()
                        } else {
                            AEConfirmationAccepted()
                        }
                    }
                }

                section("Context / Sources / Citation") {
                    AEContext(usage: .init(
                        usedTokens: 42_000,
                        maxTokens: 128_000,
                        inputTokens: 30_000,
                        outputTokens: 8_000,
                        reasoningTokens: 3_000,
                        cachedTokens: 1_000,
                        costUSD: 0.021
                    )) {
                        HStack {
                            AEContextTrigger(isOpen: $contextOpen)
                            Spacer()
                        }
                        AEContextContent(isOpen: contextOpen) {
                            AEContextContentHeader()
                            AEContextContentBody()
                            AEContextContentFooter()
                        }
                    }

                    AESources(isOpen: $sourcesOpen) {
                        AESourcesTrigger(isOpen: $sourcesOpen, count: 2)
                        AESourcesContent(isOpen: sourcesOpen) {
                            AESource(title: "AI Elements", url: URL(string: "https://elements.ai-sdk.dev"))
                            AESource(title: "AI SDK", url: URL(string: "https://ai-sdk.dev"))
                        }
                    }

                    Text("See \(Text("Attachments").underline()) for file chips.")
                        .font(.system(size: 14))
                    AEInlineCitation(
                        text: "Elements docs",
                        sources: [
                            .init(id: "1", title: "Attachments", url: URL(string: "https://elements.ai-sdk.dev/components/attachments"), quote: "grid / inline / list"),
                            .init(id: "2", title: "Message", url: URL(string: "https://elements.ai-sdk.dev/components/message")),
                        ]
                    )
                }

                section("Queue / Question / Suggestion") {
                    AEQueue {
                        AEQueueSection {
                            AEQueueSectionTrigger(isOpen: $queueOpen, title: "Pending (2)")
                            AEQueueSectionContent(isOpen: queueOpen) {
                                AEQueueList {
                                    AEQueueItem(title: "Summarize PR", description: "Waiting", completed: false)
                                    AEQueueItem(title: "Draft release notes", completed: true)
                                }
                            }
                        }
                    }

                    AEQuestion {
                        AEQuestionPrompt(text: "Which surface next?")
                        AEQuestionDescription(text: "Pick one to prioritize.")
                        AEQuestionOptions {
                            AEQuestionOption(title: "Chat composer", selected: selectedOption == 0) { selectedOption = 0 }
                            AEQuestionOption(title: "Activity timeline", selected: selectedOption == 1) { selectedOption = 1 }
                        }
                        AEQuestionActions {
                            AEQuestionSubmit {}
                        }
                    }

                    AESuggestions {
                        AESuggestion(text: "Explain Attachments") { draft = $0 }
                        AESuggestion(text: "Show Reasoning") { draft = $0 }
                        AESuggestion(text: "Wire Prompt Input") { draft = $0 }
                    }
                }

                section("Prompt Input / Model Selector / Shimmer") {
                    AEModelSelector(selection: $modelId, models: models)
                    AEShimmer(text: "Streaming response…")
                    AEPromptInput {
                        AEPromptInputHeader {
                            if !pending.isEmpty {
                                Attachments(variant: .inline) {
                                    ForEach(pending) { item in
                                        AttachmentChip(
                                            data: item,
                                            onRemove: { pending.removeAll { $0.id == item.id } }
                                        )
                                    }
                                }
                            }
                        }
                        AEPromptInputBody {
                            AEPromptInputTextarea(text: $draft, placeholder: "Message…")
                        }
                        AEPromptInputFooter {
                            AEPromptInputTools {
                                AEPromptInputButton(systemImage: "photo", label: "Photo") {}
                                AEPromptInputButton(systemImage: "paperclip", label: "File") {}
                            }
                            Spacer()
                            AEPromptInputSubmit(
                                enabled: !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                                onSubmit: {}
                            )
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(brand.border, lineWidth: 0.5)
                    )
                }

                AEConversationEmptyState(
                    title: "Catalog complete",
                    subtitle: "All chatbot AI Elements have a SwiftUI counterpart here."
                )
            }
            .padding(20)
        }
        .background(brand.background)
        .navigationTitle("AI Elements")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(brand.background, for: .navigationBar)
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Chatbot components")
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(brand.heading)
            Text("SwiftUI ports of elements.ai-sdk.dev chatbot kit.")
                .font(.system(size: 14))
                .foregroundStyle(brand.textSecondary)
        }
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(brand.textSecondary)
            content()
        }
    }
}
