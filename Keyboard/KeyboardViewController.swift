import UIKit
import SwiftUI
import Translation
import NaturalLanguage

final class KeyboardViewController: UIInputViewController {
    private var host: UIHostingController<KeyboardView>?
    override func viewDidLoad() {
        super.viewDidLoad()
        let root = KeyboardView(
            insert: { [weak self] text in self?.textDocumentProxy.insertText(text) },
            next: { [weak self] in self?.advanceToNextInputMode() },
            hideKeyboard: { [weak self] in self?.dismissKeyboard() }
        )
        let controller = UIHostingController(rootView: root)
        addChild(controller)
        controller.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(controller.view)
        NSLayoutConstraint.activate([
            controller.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            controller.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            controller.view.topAnchor.constraint(equalTo: view.topAnchor),
            controller.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            view.heightAnchor.constraint(equalToConstant: 340)
        ])
        controller.didMove(toParent: self)
        host = controller
    }
}

struct KeyboardView: View {
    let insert: (String) -> Void
    let next: () -> Void
    let hideKeyboard: () -> Void
    @State private var draft = ""
    @State private var result = ""
    @State private var status = "Gõ nội dung, chọn ngôn ngữ rồi nhấn Dịch."
    @State private var source = "vi"
    @State private var target = "en"
    @State private var autoDetect = true
    @State private var online = false
    @State private var uppercase = false
    @State private var config: TranslationSession.Configuration?
    @State private var pending = ""
    @State private var activeSource = ""
    @State private var activeTarget = ""
    @State private var isWorking = false
    // 32 ngôn ngữ giống app chính; bàn phím dùng nhãn ngắn (mã) cho gọn.
    private let languages = [
        ("ar", "AR"), ("bn", "BN"), ("bg", "BG"), ("zh-CN", "ZH-CN"), ("zh-TW", "ZH-TW"),
        ("cs", "CS"), ("da", "DA"), ("nl", "NL"), ("en", "EN"), ("fi", "FI"),
        ("fr", "FR"), ("de", "DE"), ("el", "EL"), ("hi", "HI"), ("hu", "HU"),
        ("id", "ID"), ("it", "IT"), ("ja", "JA"), ("ko", "KO"), ("ms", "MS"),
        ("no", "NO"), ("pl", "PL"), ("pt", "PT"), ("ro", "RO"), ("ru", "RU"),
        ("sk", "SK"), ("es", "ES"), ("sv", "SV"), ("th", "TH"), ("tr", "TR"),
        ("uk", "UK"), ("vi", "VI")
    ]
    private let rows = [Array("qwertyuiop"), Array("asdfghjkl"), Array("zxcvbnm")]
    var body: some View {
        VStack(spacing: 5) {
            HStack {
                Picker("Từ", selection: $source) { ForEach(languages, id: \.0) { Text($0.1).tag($0.0) } }
                    .pickerStyle(.menu).disabled(isWorking)
                Button("⇄") { swap(&source, &target); autoDetect = false; status = "Đã đổi chiều dịch." }.disabled(isWorking)
                Picker("Sang", selection: $target) { ForEach(languages, id: \.0) { Text($0.1).tag($0.0) } }
                    .pickerStyle(.menu).disabled(isWorking)
                Spacer()
                Button("Dịch") { translate() }.buttonStyle(.borderedProminent).disabled(isWorking || draft.isEmpty)
                Button("Chèn") { insert(result); draft = ""; result = ""; status = "Đã chèn bản dịch." }.buttonStyle(.bordered).disabled(result.isEmpty)
            }.font(.caption)
            HStack(spacing: 8) {
                Toggle("Tự nhận diện", isOn: $autoDetect).font(.caption2).disabled(isWorking)
                Toggle("Online", isOn: $online).font(.caption2).disabled(isWorking)
                Spacer()
                Button { UIPasteboard.general.string = result; status = "Đã sao chép bản dịch." } label: { Label("Sao chép", systemImage: "doc.on.doc") }
                    .font(.caption2).buttonStyle(.bordered).disabled(result.isEmpty)
                Button { hideKeyboard() } label: { Label("Ẩn", systemImage: "keyboard.chevron.compact.down") }
                    .font(.caption2).buttonStyle(.bordered)
            }
            if online {
                Text("Online cần Full Access cho bàn phím (Cài đặt → Bàn phím).").font(.caption2).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading)
            }
            Text(result.isEmpty ? (draft.isEmpty ? status : draft + "\n" + status) : result)
                .font(.system(size: 14)).foregroundStyle(.primary).lineLimit(2).frame(maxWidth: .infinity, minHeight: 38, alignment: .leading)
                .padding(.horizontal, 8).background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 8))
            ForEach(rows.indices, id: \.self) { row in
                HStack(spacing: 4) {
                    if row == 2 { key("⇧") { uppercase.toggle() } }
                    ForEach(rows[row], id: \.self) { char in
                        let value = uppercase ? String(char).uppercased() : String(char)
                        key(value) { draft += value; result = "" }
                    }
                    if row == 2 { key("⌫") { if !draft.isEmpty { draft.removeLast(); result = "" } } }
                }
            }
            HStack(spacing: 4) {
                key("🌐") { next() }
                key(",") { draft += ","; result = "" }
                key("dấu cách", flexible: true) { draft += " "; result = "" }
                key(".") { draft += "."; result = "" }
                key("Xóa") { draft = ""; result = "" }
            }
        }
        // Dùng màu hệ thống để tự thích ứng sáng/tối; tránh chữ cố định bị chìm vào nền trắng.
        .padding(6).background(Color(uiColor: .systemBackground))
        .translationTask(config) { session in
            let text = pending
            do {
                let response = try await session.translate(text)
                // Tránh hiển thị kết quả cũ nếu người dùng đã sửa bản nháp trong lúc dịch.
                if draft == text { result = response.targetText; status = "Chọn Chèn để đưa bản dịch vào ứng dụng, hoặc Sao chép." }
            } catch { status = "Không dịch được. Hãy chuẩn bị ngôn ngữ trong app hoặc thử cặp khác."; result = "" }
            isWorking = false
        }
    }
    private func key(_ label: String, flexible: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) { Text(label).font(.system(size: label.count > 3 ? 12 : 19)).frame(maxWidth: .infinity).frame(height: 40) }
            .buttonStyle(.plain).foregroundStyle(.primary).background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 5))
            .frame(maxWidth: flexible ? .infinity : 60)
            .accessibilityLabel(label)
    }
    private func translate() {
        if autoDetect {
            guard let detected = detectedLanguage(draft) else { status = "Không nhận diện được ngôn ngữ; hãy nhập thêm chữ hoặc tắt tự nhận diện và chọn thủ công."; return }
            source = detected
        }
        guard source != target else { status = "Chọn hai ngôn ngữ khác nhau."; return }
        if online { Task { await translateOnline() }; return }
        pending = draft
        result = ""
        status = "Đang dịch…"
        isWorking = true
        if config != nil && activeSource == source && activeTarget == target { config?.invalidate() }
        else { activeSource = source; activeTarget = target; config = .init(source: .init(identifier: source), target: .init(identifier: target)) }
    }
    private func detectedLanguage(_ text: String) -> String? {
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(text)
        guard let code = recognizer.dominantLanguage?.rawValue else { return nil }
        // Natural Language có thể báo script thay vì vùng cho tiếng Trung.
        let normalized: String
        if code == "zh-Hans" || code == "zh" { normalized = "zh-CN" }
        else if code == "zh-Hant" { normalized = "zh-TW" }
        else { normalized = code }
        return languages.contains(where: { $0.0 == normalized }) ? normalized : nil
    }
    @MainActor private func translateOnline() async {
        guard draft.utf8.count <= 500 else { status = "MyMemory chỉ nhận tối đa 500 byte mỗi lần. Hãy chia nhỏ văn bản."; return }
        let text = draft
        let from = source
        let to = target
        isWorking = true
        result = ""
        status = "Đang gửi văn bản đến MyMemory…"
        defer { isWorking = false }
        var components = URLComponents(string: "https://api.mymemory.translated.net/get")!
        components.queryItems = [URLQueryItem(name: "q", value: text), URLQueryItem(name: "langpair", value: "\(from)|\(to)")]
        guard let url = components.url else { status = "Không tạo được yêu cầu dịch."; return }
        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else { throw KeyboardOnlineError.server }
            let parsed = try JSONDecoder().decode(KeyboardMyMemoryResponse.self, from: data)
            guard parsed.responseStatus == 200, let translated = parsed.responseData?.translatedText, !translated.isEmpty else {
                status = "Không thể dịch: " + (parsed.responseDetails ?? "Dịch vụ không hỗ trợ hoặc hết hạn mức.")
                return
            }
            result = translated
            status = "Dịch trực tuyến bởi MyMemory."
        } catch { status = "Không thể kết nối hoặc đọc kết quả dịch: \(error.localizedDescription)" }
    }
}

private struct KeyboardMyMemoryResponse: Decodable {
    struct Data: Decodable { let translatedText: String? }
    let responseData: Data?
    let responseStatus: Int?
    let responseDetails: String?
}
private enum KeyboardOnlineError: Error { case server }
