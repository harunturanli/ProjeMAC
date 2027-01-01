import ProjeMACCore
import SwiftUI

/// Sheet for what customer documents show at the top. Nothing changes until "Kaydet" is pressed.
struct CustomerInfoView: View {
    @ObservedObject var vm: ProjectViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var company: CompanyProfile
    @State private var customer: String
    @State private var problem: String?

    init(vm: ProjectViewModel) {
        self.vm = vm
        _company = State(initialValue: vm.companyStore.load())
        _customer = State(initialValue: vm.project.customerName ?? "")
    }

    var body: some View {
        VStack(spacing: 0) {
            Text(L("Firma ve Müşteri Bilgileri"))
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding([.horizontal, .top], 20)
            Form {
                Section {
                    TextField(L("Firma Adı"), text: $company.name)
                    LabeledContent(L("Logo")) {
                        HStack(spacing: 10) {
                            if let image = company.logo.flatMap(NSImage.init(data:)) {
                                // White like the paper, so that a white logo is noticed here
                                Image(nsImage: image)
                                    .resizable()
                                    .aspectRatio(contentMode: .fit)
                                    .frame(maxWidth: 130, maxHeight: 40)
                                    .padding(4)
                                    .background(.white, in: RoundedRectangle(cornerRadius: 4))
                                    .accessibilityLabel(L("Seçili logo"))
                            }
                            Button(company.logo == nil ? L("Seç…") : L("Değiştir…"), action: chooseLogo)
                                .tip(L("Logo"), L("PDF ve PNG çıktılarının üstünde görünen görsel"))
                            if company.logo != nil {
                                Button(L("Kaldır")) { company.logo = nil }
                                    .tip(L("Kaldır"), L("Logoyu çıktılardan kaldırır"))
                            }
                        }
                    }
                } header: {
                    Text(L("Firmanız"))
                } footer: {
                    Text(problem ?? L("Bu Mac'teki bütün projelerde kullanılır. Logoda firma adı yazıyorsa adı boş bırakabilirsiniz."))
                        .font(.caption)
                        .foregroundStyle(problem == nil ? Color.secondary : Color.red)
                }
                Section {
                    TextField(L("Müşteri Adı"), text: $customer)
                } header: {
                    Text(L("Müşteri"))
                } footer: {
                    Text(L("Yalnızca bu projede kullanılır."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .formStyle(.grouped)
            Divider()
            HStack {
                Text(L("Müşteri PDF ve PNG'sinin üstünde görünür."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button(L("Vazgeç"), role: .cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button(L("Kaydet")) {
                    if vm.updateCustomerInfo(company: company, customerName: customer) {
                        dismiss()
                    } else {
                        problem = L("Logo bu Mac'e kaydedilemedi.")
                    }
                }
                .keyboardShortcut(.defaultAction)
            }
            .padding(14)
        }
        .frame(width: 500, height: 390)
    }

    private func chooseLogo() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image, .pdf]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        if let logo = CompanyProfileStore.logo(from: url) {
            company.logo = logo
            problem = nil
        } else {
            problem = L("Bu dosya resim olarak okunamadı.")
        }
    }
}
