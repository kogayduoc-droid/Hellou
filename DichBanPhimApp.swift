import SwiftUI
import Translation
import UIKit

@main
struct DichBanPhimApp: App {
    var body: some Scene { WindowGroup { HomeView() } }
}

struct HomeView: View {
    @Environment(\.colorScheme) private var colorScheme
    @State private var input = ""
    @State private var output = ""
    @State private var source = "vi"
    @State private var target = "en"
    @State private var config: TranslationSession.Configuration?
    @State private var activeSource = ""
    @State private var activeTarget = ""
    @State private var pending = ""
    @State private var status = ""
    @State private var isWorking = false
    @State private var online = false
    // Availability differs between Apple's offline models and the online provider.
    private let languages = [("ar", "Ả Rập"), ("bn", "Bengal"), ("bg", "Bulgaria"), ("zh-CN", "Trung Quốc giản thể"), ("zh-TW", "Trung Quốc phồn thể"), ("cs", "Séc"), ("da", "Đan Mạch"), ("nl", "Hà Lan"), ("en", "English"), ("fi", "Phần Lan"), ("fr", "Pháp"), ("de", "Đức"), ("el", "Hy Lạp"), ("hi", "Hindi"), ("hu", "Hungary"), ("id", "Indonesia"), ("it", "Ý"), ("ja", "Nhật"), ("ko", "Hàn"), ("ms", "Malaysia"), ("no", "Na Uy"), ("pl", "Ba Lan"), ("pt", "Bồ Đào Nha"), ("ro", "Romania"), ("ru", "Nga"), ("sk", "Slovakia"), ("es", "Tây Ban Nha"), ("sv", "Thụy Điển"), ("th", "Thái"), ("tr", "Thổ Nhĩ Kỳ"), ("uk", "Ukraina"), ("vi", "Tiếng Việt")]

    private var background: Color { Color(uiColor: .systemGroupedBackground) }
    private var card: Color { Color(uiColor: .secondarySystemGroupedBackground) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Giao tiếp không rào cản").font(.title.bold())
                        Text("Dịch trên thiết bị và sao chép nhanh bản dịch.").font(.subheadline).foregroundStyle(.secondary)
                    }
                    HStack(spacing: 6) {
                        Picker("Từ", selection: $source) { ForEach(languages, id: \.0) { Text($0.1).tag($0.0) } }
                        Button { swap(&source, &target) } label: { Image(systemName: "arrow.left.arrow.right") }.accessibilityLabel("Đổi ngôn ngữ")
                        Picker("Sang", selection: $target) { ForEach(languages, id: \.0) { Text($0.1).tag($0.0) } }
                    }.buttonStyle(.bordered).disabled(isWorking)
                    Toggle("Dịch trực tuyến (MyMemory)", isOn: $online).disabled(isWorking)
                    Text(online ? "Văn bản sẽ được gửi đến MyMemory qua Internet. Không nhập thông tin nhạy cảm." : "Ngoại tuyến: cần tải ngôn ngữ trước; Apple không hỗ trợ mọi cặp.").font(.footnote).foregroundStyle(.secondary)
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Văn bản gốc").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                        TextEditor(text: $input).frame(minHeight: 120).scrollContentBackground(.hidden).foregroundStyle(.primary)
                    }.padding(14).background(card, in: RoundedRectangle(cornerRadius: 16))
                    Button { translate() } label: {
                        HStack { if isWorking { ProgressView().tint(.white) }; Text(isWorking ? "Đang dịch…" : "Dịch văn bản").bold(); Spacer(); Image(systemName: "arrow.right") }
                            .frame(maxWidth: .infinity).padding(.vertical, 6)
                    }.buttonStyle(.borderedProminent).disabled(isWorking || input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    if !status.isEmpty { Text(status).font(.footnote).foregroundStyle(.secondary) }
                    if !output.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("Bản dịch").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                                Spacer()
                                Button { UIPasteboard.general.string = output; status = "Đã sao chép bản dịch." } label: { Label("Sao chép", systemImage: "doc.on.doc") }
                                    .font(.subheadline).buttonStyle(.bordered)
                            }
                            Text(output).frame(maxWidth: .infinity, alignment: .leading).textSelection(.enabled)
                        }.padding(14).background(card, in: RoundedRectangle(cornerRadius: 16))
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Bật bàn phím").font(.headline)
                        Text("Cài đặt → Cài đặt chung → Bàn phím → Bàn phím → Thêm bàn phím mới → Dịch Bàn Phím.").font(.subheadline)
                        Text("Trong LiveContainer, bàn phím mở rộng có thể không được cài hoặc nhận diện. Hãy cài ứng dụng đã ký cùng tiện ích để kiểm tra bàn phím.").font(.footnote).foregroundStyle(.secondary)
                    }.padding(14).frame(maxWidth: .infinity, alignment: .leading).background(card, in: RoundedRectangle(cornerRadius: 16))
                }.padding()
            }.background(background).navigationTitle("Dịch Bàn Phím").navigationBarTitleDisplayMode(.inline)
            .translationTask(config) { session in
                let text = pending
                do {
                    let result = try await session.translate(text)
                    output = result.targetText
                    status = "Đã dịch trên thiết bị."
                } catch { status = "Không thể dịch: \(error.localizedDescription). Hãy kiểm tra cặp ngôn ngữ và dữ liệu đã tải." }
                isWorking = false
            }
        }.tint(.blue)
    }
    private func translate() {
        guard source != target else { status = "Hãy chọn hai ngôn ngữ khác nhau."; return }
        if online { Task { await translateOnline() }; return }
        pending = input
        output = ""
        status = "Đang chuẩn bị ngôn ngữ…"
        isWorking = true
        if config != nil && activeSource == source && activeTarget == target { config?.invalidate() }
        else {
            activeSource = source; activeTarget = target
            config = .init(source: .init(identifier: source), target: .init(identifier: target))
        }
    }
    @MainActor private func translateOnline() async {
        guard input.utf8.count <= 500 else { status = "MyMemory chỉ nhận tối đa 500 byte mỗi lần. Hãy chia nhỏ văn bản."; return }
        let text = input
        let from = source
        let to = target
        isWorking = true
        output = ""
        status = "Đang gửi văn bản đến MyMemory…"
        defer { isWorking = false }
        var components = URLComponents(string: "https://api.mymemory.translated.net/get")!
        components.queryItems = [URLQueryItem(name: "q", value: text), URLQueryItem(name: "langpair", value: "\(from)|\(to)")]
        guard let url = components.url else { status = "Không tạo được yêu cầu dịch."; return }
        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else { throw OnlineError.server }
            let parsed = try JSONDecoder().decode(MyMemoryResponse.self, from: data)
            guard parsed.responseStatus == 200, let translated = parsed.responseData?.translatedText, !translated.isEmpty else {
                status = "Không thể dịch: " + (parsed.responseDetails ?? "Dịch vụ không hỗ trợ hoặc hết hạn mức.")
                return
            }
            output = translated
            status = "Dịch trực tuyến bởi MyMemory."
        } catch { status = "Không thể kết nối hoặc đọc kết quả dịch: \(error.localizedDescription)" }
    }
}

private struct MyMemoryResponse: Decodable {
    struct Data: Decodable { let translatedText: String? }
    let responseData: Data?
    let responseStatus: Int?
    let responseDetails: String?
}
private enum OnlineError: Error { case server }

