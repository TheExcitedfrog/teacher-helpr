import SwiftUI
import SwiftData

struct RecordsListView: View {
    @Query(sort: \LessonRecord.createdAt, order: .reverse) private var lessons: [LessonRecord]
    @State private var filterStatus: RecordStatus? = nil
    @State private var searchText = ""

    private var pendingCount: Int {
        lessons.filter { $0.status == .recorded }.count
    }

    private var filteredLessons: [LessonRecord] {
        var result = lessons
        if let filter = filterStatus {
            result = result.filter { $0.status == filter }
        }
        if !searchText.isEmpty {
            result = result.filter {
                $0.displayTitle.localizedCaseInsensitiveContains(searchText) ||
                $0.subject.localizedCaseInsensitiveContains(searchText)
            }
        }
        return result
    }

    var body: some View {
        NavigationStack {
            List {
                // 批量处理入口
                if pendingCount > 0 {
                    Section {
                        Button {
                            // TODO: 批量处理
                        } label: {
                            HStack {
                                Image(systemName: "arrow.clockwise.circle.fill")
                                    .foregroundStyle(.blue)
                                Text("一键处理全部（\(pendingCount)条待处理）")
                                    .fontWeight(.medium)
                            }
                        }
                    }
                }

                // 记录列表
                Section {
                    ForEach(filteredLessons) { lesson in
                        NavigationLink {
                            WorkspaceView(lesson: lesson)
                        } label: {
                            LessonCardView(lesson: lesson)
                        }
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                    }
                    .onDelete(perform: deleteLessons)
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("全部记录")
            .searchable(text: $searchText, prompt: "搜索课程名称或科目")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button("全部") { filterStatus = nil }
                        Button("待处理") { filterStatus = .recorded }
                        Button("已完成") { filterStatus = .completed }
                        Button("处理失败") { filterStatus = .failed }
                    } label: {
                        Image(systemName: "line.3.horizontal.decrease.circle")
                    }
                }
            }
        }
    }

    private func deleteLessons(at offsets: IndexSet) {
        // TODO: 删除对应记录及文件
    }
}
