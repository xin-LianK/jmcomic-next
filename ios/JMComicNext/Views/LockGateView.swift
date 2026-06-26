import SwiftUI

struct LockGateView: View {
    @EnvironmentObject private var library: LocalLibraryStore
    @State private var input = ""
    @State private var errorMessage: String?

    var body: some View {
        ZStack {
            JMBackground()
            VStack(alignment: .leading, spacing: 18) {
                Text("JMcomic Next")
                    .font(JMDesign.display(22, weight: .heavy))
                    .foregroundStyle(JMDesign.paper)

                Text("输入开屏密码")
                    .font(JMDesign.display(30, weight: .black))
                    .foregroundStyle(JMDesign.paper)

                SecureField("密码", text: $input)
                    .font(JMDesign.body(18, weight: .bold))
                    .textContentType(.password)
                    .keyboardType(.numberPad)
                    .padding(14)
                    .background(JMDesign.panel.opacity(0.92))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .foregroundStyle(JMDesign.paper)
                    .tint(JMDesign.teal)

                if let errorMessage {
                    Text(errorMessage)
                        .font(JMDesign.body(13, weight: .bold))
                        .foregroundStyle(JMDesign.vermilion)
                }

                Button {
                    if !library.unlock(with: input) {
                        errorMessage = "密码不正确"
                    }
                } label: {
                    HStack {
                        Text("解锁")
                        Spacer()
                        Image(systemName: "lock.open")
                    }
                    .font(JMDesign.body(16, weight: .bold))
                    .padding(16)
                    .background(JMDesign.teal)
                    .foregroundStyle(JMDesign.ink)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }
            }
            .padding(22)
            .jmPanel(tint: JMDesign.teal)
            .padding(18)
        }
    }
}
