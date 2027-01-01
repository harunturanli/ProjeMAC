import ProjeMACCore
import SwiftUI

/// Sheet for what documents show at the top. Nothing changes until "Kaydet" is pressed.
struct CustomerInfoView: View {
    @ObservedObject var vm: ProjectViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var companyName: String
    @State private var companyLogo: Data?
    @State private var isLogoForNewProjects: Bool
    @State private var customerName: String
    @State private var customerLogo: Data?
    @State private var problem: String?

    init(vm: ProjectViewModel) {
        self.vm = vm
        let company = vm.companyStore.load()
        // An older project shows the logo of this Mac here already
        let logo = vm.logos.isCompanyDecided ? vm.logos.company : company.logo
        _companyName = State(initialValue: company.name)
        _companyLogo = State(initialValue: logo)
        _isLogoForNewProjects = State(initialValue: company.logo == logo)
        _customerName = State(initialValue: vm.project.customerName ?? "")
        _customerLogo = State(initialValue: vm.logos.customer)
    }

    var body: some View {
        VStack(spacing: 0) {
            Text(L("Firma ve Müşteri Bilgileri"))
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding([.horizontal, .top], 20)
            Form {
                Section {
                    TextField(L("Firma Adı"), text: $companyName)
                    LogoField(title: L("Firma Logosu"), logo: $companyLogo, problem: $problem)
                    Toggle(L("Logoyu yeni projelerde de kullan"), isOn: $isLogoForNewProjects)
                } header: {
                    Text(L("Firmanız"))
                } footer: {
                    footer(L("Firma adı bu Mac'teki bütün projelerde kullanılır, logo ise bu projeyle saklanır. Logoda firma adı yazıyorsa adı boş bırakabilirsiniz."))
                }
                Section {
                    TextField(L("Müşteri Adı"), text: $customerName)
                    LogoField(title: L("Müşteri Logosu"), logo: $customerLogo, problem: $problem)
                } header: {
                    Text(L("Müşteri"))
                } footer: {
                    footer(L("Yalnızca bu projede kullanılır."))
                }
            }
            .formStyle(.grouped)
            Divider()
            HStack {
                Text(problem ?? L("PDF, PNG, Excel ve yazdırma çıktılarının üstünde görünür."))
                    .font(.caption)
                    .foregroundStyle(problem == nil ? Color.secondary : Color.red)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer()
                Button(L("Vazgeç"), role: .cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button(L("Kaydet"), action: save)
                    .keyboardShortcut(.defaultAction)
            }
            .padding(14)
        }
        .frame(width: 520, height: 520)
    }

    private func footer(_ text: String) -> some View {
        Text(text).font(.caption).foregroundStyle(.secondary)
    }

    private func save() {
        let isSaved = vm.updateCustomerInfo(
            companyName: companyName, customerName: customerName, companyLogo: companyLogo, customerLogo: customerLogo,
            isLogoForNewProjects: isLogoForNewProjects
        )
        if isSaved { dismiss() } else { problem = L("Logo bu Mac'e kaydedilemedi.") }
    }
}

/// Preview of a logo with the buttons to choose, change and remove it.
private struct LogoField: View {
    let title: String
    @Binding var logo: Data?
    @Binding var problem: String?

    var body: some View {
        LabeledContent(title) {
            HStack(spacing: 10) {
                if let image = logo.flatMap(NSImage.init(data:)) {
                    // White like the paper, so that a white logo is noticed here
                    Image(nsImage: image)
                        .resizable()
                        .interpolation(.high)
                        .aspectRatio(contentMode: .fit)
                        .frame(maxWidth: 130, maxHeight: 40)
                        .padding(4)
                        .background(.white, in: RoundedRectangle(cornerRadius: 4))
                        .accessibilityLabel(L("Seçili logo"))
                }
                Button(logo == nil ? L("Seç…") : L("Değiştir…"), action: choose)
                    .tip(title, L("PDF, PNG, Excel ve baskıların üstünde görünen görsel"))
                if logo != nil {
                    Button(L("Kaldır")) {
                        logo = nil
                        problem = nil
                    }
                    .tip(L("Kaldır"), L("Logoyu çıktılardan kaldırır"))
                }
            }
        }
    }

    private func choose() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image, .pdf]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            logo = try CompanyProfileStore.logo(from: url)
            problem = nil
        } catch {
            problem = UserMessage.text(for: error)
        }
    }
}
