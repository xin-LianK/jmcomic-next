import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var api: JMAPIClient
    @EnvironmentObject private var library: LocalLibraryStore

    var body: some View {
        NavigationStack {
            ZStack {
                JMBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("控制台")
                                .font(JMDesign.display(42, weight: .black))
                                .foregroundStyle(JMDesign.paper)
                            Text("切换 API 域名和图片分流。")
                                .font(JMDesign.body(14, weight: .semibold))
                                .foregroundStyle(JMDesign.porcelain.opacity(0.68))
                        }

                        VStack(alignment: .leading, spacing: 14) {
                            Text("API")
                                .font(JMDesign.code(12, weight: .bold))
                                .tracking(2)
                                .foregroundStyle(JMDesign.teal)

                            Picker("域名", selection: $api.baseURLString) {
                                ForEach(api.apiCandidates, id: \.self) { host in
                                    Text(host).tag(host)
                                }
                            }
                            .pickerStyle(.menu)
                            .tint(JMDesign.teal)

                            Picker("图片分流", selection: $api.imageShunt) {
                                ForEach(["1", "2", "3", "4"], id: \.self) { item in
                                    Text("线路 \(item)").tag(item)
                                }
                            }
                            .pickerStyle(.segmented)
                            .tint(JMDesign.olive)
                        }
                        .jmPanel(tint: JMDesign.teal)

                        VStack(alignment: .leading, spacing: 14) {
                            Text("安全")
                                .font(JMDesign.code(12, weight: .bold))
                                .tracking(2)
                                .foregroundStyle(JMDesign.vermilion)

                            Toggle(isOn: Binding(
                                get: { library.passcodeEnabled },
                                set: { library.setPasscodeEnabled($0) }
                            )) {
                                Text("开屏密码")
                                    .font(JMDesign.body(14, weight: .bold))
                                    .foregroundStyle(JMDesign.paper)
                            }
                            .tint(JMDesign.vermilion)

                            if library.passcodeEnabled {
                                SecureField("密码", text: $library.passcode)
                                    .font(JMDesign.body(15, weight: .semibold))
                                    .textContentType(.password)
                                    .keyboardType(.numberPad)
                                    .padding(12)
                                    .background(JMDesign.ink.opacity(0.72))
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                    .foregroundStyle(JMDesign.paper)
                                    .tint(JMDesign.teal)

                                Text("默认密码为 0000，建议开启后立即修改。")
                                    .font(JMDesign.body(12, weight: .semibold))
                                    .foregroundStyle(JMDesign.porcelain.opacity(0.62))
                            }
                        }
                        .jmPanel(tint: JMDesign.vermilion)

                        VStack(alignment: .leading, spacing: 12) {
                            Text("版本")
                                .font(JMDesign.code(12, weight: .bold))
                                .tracking(2)
                                .foregroundStyle(JMDesign.amber)
                            SettingRow(label: "iOS Port", value: "0.1.0")
                            SettingRow(label: "Source", value: "jmcomic-next")
                        }
                        .jmPanel(tint: JMDesign.amber)
                    }
                    .padding(16)
                }
            }
            .navigationTitle("设置")
        }
    }
}

private struct SettingRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
                .font(JMDesign.body(14, weight: .semibold))
                .foregroundStyle(JMDesign.porcelain.opacity(0.72))
            Spacer()
            Text(value)
                .font(JMDesign.code(13, weight: .bold))
                .foregroundStyle(JMDesign.paper)
        }
        .padding(.vertical, 6)
    }
}
