import Foundation

/// The logos shown on the documents of one project, as PNG. They are stored in the project file itself.
public struct ProjectLogos: Equatable, Sendable {
    public var company: Data?
    public var customer: Data?
    /// False for a project from before logos were part of the file. It takes over the logo that was kept on this Mac;
    /// true together with no logo means that it was removed on purpose.
    public var isCompanyDecided: Bool

    public init(company: Data? = nil, customer: Data? = nil, isCompanyDecided: Bool = false) {
        self.company = company
        self.customer = customer
        self.isCompanyDecided = isCompanyDecided || company != nil
    }
}
