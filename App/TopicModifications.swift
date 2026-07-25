import Common
import Foundation
import SwiftData
import SwiftUI

struct TopicModificationView: View {
    @Environment(\.modelContext) var modelContext
    @Query var allMemories: [MemoryItem]
    @Query var allTopics: [TopicItem]

    let modification: TopicModification
    let indentSize: CGFloat = 24

    var body: some View {
        VStack(alignment: .leading) {
            switch modification {
            case let .added(parent, memories, handle):
                if let parent {
                    topicExpanded(for: parent)
                    topicExpanded(for: .created(handle))
                        .padding(.leading, indentSize)
                } else {
                    topicExpanded(for: .created(handle))
                }
                MemoryStack(memories: allMemories.filter { memories.contains($0.id) })
                    .padding(.leading, parent != nil ? indentSize * 2 : indentSize)
            case let .associate(memories, topic):
                topicExpanded(for: topic)
                HStack {
                    Image(systemName: "plus.circle.fill")
                        .foregroundStyle(.green)
                    MemoryStack(memories: allMemories.filter { memories.contains($0.id) })
                }
            case let .disassociate(memories, topic):
                topicExpanded(for: topic)
                HStack {
                    Image(systemName: "minus.circle.fill")
                        .foregroundStyle(.red)
                    MemoryStack(memories: allMemories.filter { memories.contains($0.id) })
                }
            case let .removed(topic):
                if let topicItem: TopicItem = modelContext.registeredModel(for: topic) {
                    HStack {
                        Text(topicItem.name ?? String(localized: "Unnamed topic"))
                            .strikethrough()
                        Spacer()
                        Image(systemName: "chevron.down")
                    }
                    if let memories = topicItem.memories {
                        MemoryStack(memories: memories)
                            .padding(.leading, indentSize)
                    }
                } else {
                    Text("Invalid topic reference, please reject")
                        .foregroundStyle(.red)
                }
            }
        }
    }

    func topicExpanded(for reference: TopicReference) -> some View {
        HStack {
            #if os(macOS)
                Image(systemName: "chevron.down")
            #endif
            if let reference = TopicItemReference(topicReference: reference, modelContext: modelContext) {
                Text(String(topcItemReference: reference))
            } else {
                Text("Invalid topic reference, please reject")
                    .foregroundStyle(.red)
            }
            #if os(iOS)
                Spacer()
                Image(systemName: "chevron.down")
            #endif
        }
    }
}

enum TopicItemReference {
    case created(TopicCreationHandle)
    case existing(TopicItem)

    init?(topicReference: TopicReference, modelContext: ModelContext) {
        switch topicReference {
        case let .created(handle):
            self = .created(handle)
        case let .existing(topic):
            if let topicItem: TopicItem = modelContext.registeredModel(for: topic) {
                self = .existing(topicItem)
            } else {
                return nil
            }
        }
    }
}

extension String {
    init(topcItemReference value: TopicItemReference) {
        switch value {
        case let .existing(topic):
            self = topic.name ?? String(localized: "unnamed topic")
        case let .created(handle):
            self = String(String(emojisByTopicCreationHandle: handle).dropLast(12))
        }
    }
}

private struct MemoryStack: View {
    let memories: [MemoryItem]
    @State var isExpanded = false

    var body: some View {
        Button {
            isExpanded = true
        } label: {
            if memories.count == 1 {
                Text(singleMemoryName(memories[0]))
            } else if let leading = memories.first {
                Text("\(singleMemoryName(leading)) and \(memories.count - 1) more")
            } else {
                Text("nothing")
            }
        }
        .sheet(isPresented: $isExpanded) {
            NavigationStack {
                List {
                    ForEach(memories) { memory in
                        SearchPage.CandidateItem(memory)
                    }
                }
                .frame(minHeight: 60, idealHeight: CGFloat(memories.count) * 60)
                .listStyle(.plain)
                .navigationTitle("Memory list")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close", systemImage: "xmark", role: .close) {
                            isExpanded = false
                        }
                    }
                }
            }
        }
        .buttonStyle(.plain)
    }

    private func singleMemoryName(_ item: MemoryItem) -> String {
        if let title = item.title {
            "\"\(title)\""
        } else {
            String(localized: "unnamed memory")
        }
    }
}

#Preview {
    let generateDemoModelContainer: () -> ModelContainer = {
        try! ModelContainer(for: TopicItem.self, MemoryItem.self, configurations: .init(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
    }
    List {
        TopicModificationView(modification: .added(parent: nil, memories: Set(), handle: TopicCreationHandle()))
        TopicModificationView(modification: .added(parent: .created(TopicCreationHandle()), memories: Set(), handle: TopicCreationHandle()))
    }
    .modelContainer(generateDemoModelContainer())
}
