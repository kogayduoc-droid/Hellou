import SwiftUI
import Translation

@main
struct DichBanPhimApp: App {
    var body: some Scene { WindowGroup { HomeView() } }
}

struct HomeView: View {
    @State private var input = ""
    @State private var output = ""
    @State private var source = "vi"
    @State private var target = "en"
    @State private var config: TranslationSession.Configuration?
    @State private var pending = ""
    @State private var status = ""
    private let languages = [("vi", "Tiếng Việt"), ("en", "English"), ("fr", "Français"), ("es", "Español"), ("ja", "日本語"), ("ko", "한국어"), ("zh", "中文"), ("de", "Deutsch")]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Giao tiếp không rào cản").font(.largeTitle.bold())
                    Text("Dịch trên thiết bị và chèn bản dịch ngay từ bàn phím.").foregroundStyle(.secondary)
                    HStack {
                        Picker("Từ", selection: $source) { ForEach(languages, id: \.0) { Text($0.1).tag($0.0) } }
                        Button { swap(&source, &target) } label: { Image(systemName: "arrow.left.arrow.right") }
                        Picker("Sang", selection: $target) { ForEach(languages, id: \.0) { Text($0.1).tag($0.0) } }
                    }.buttonStyle(.bordered)
                    TextEditor(text: $input).frame(height: 120).padding(8).scrollContentBackground(.hidden).background(.white, in: RoundedRectangle(cornerRadius: 16))
                    Button("Dịch văn bản") { translate() }.buttonStyle(.borderedProminent).disabled(input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    if !status.isEmpty { Text(status).font(.footnote).foregroundStyle(.secondary) }
                    if !output.isEmpty { Text(output).frame(maxWidth: .infinity, alignment: .leading).padding().background(.white, in: RoundedRectangle(cornerRadius: 16)).textSelection(.enabled) }
                    Divider()
                    Text("Bật bàn phím").font(.title2.bold())
                    Text("Mở Cài đặt → Cài đặt chung → Bàn phím → Bàn phím → Thêm bàn phím mới → Dịch Bàn Phím. Trong ứng dụng khác, giữ phím 🌐 để chuyển bàn phím.")
                    Text("Mở ứng dụng này để chuẩn bị cặp ngôn ngữ trước. Apple có thể yêu cầu tải dữ liệu và không hỗ trợ mọi cặp, kể cả tiếng Việt trên một số phiên bản.").font(.footnote).foregroundStyle(.secondary)
                }.padding()
            }.background(Color(red: 0.95, green: 0.97, blue: 1))
            .navigationTitle("Dịch Bàn Phím")
            .translationTask(config) { session in
                let text = pending
                do {
                    let result = try await session.translate(text)
                    output = result.targetText
                    status = "Đã dịch trên thiết bị."
                } catch { status = "Không thể dịch: \(error.localizedDescription). Hãy kiểm tra cặp ngôn ngữ và dữ liệu đã tải." }
            }
        }
    }
    private func translate() {
        guard source != target else { status = "Hãy chọn hai ngôn ngữ khác nhau."; return }
        pending = input
        output = ""
        status = "Đang chuẩn bị / dịch…"
        if config?.source == Locale.Language(identifier: source) && config?.target == Locale.Language(identifier: target) { config?.invalidate() }
        else { config = .init(source: .init(identifier: source), target: .init(identifier: target)) }
    }
}
