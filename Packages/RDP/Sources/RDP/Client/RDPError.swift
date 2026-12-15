import Foundation

/// Why an RDP connection could not be made, or ended.
///
/// The cases say what happened, not how to put it to a person: the app does
/// that, in their language.
public enum RDPError: Error, Equatable, Sendable {
    /// A PDU ended before a field it should hold.
    case truncated(String)
    /// A PDU held something that cannot be right.
    case malformed(String)
    /// The server asked for something this client does not do.
    case unsupported(String)
    /// The connection closed.
    case connectionClosed
    /// Nothing came back in time.
    case timedOut

    /// The server turned down every kind of security offered to it.
    case negotiationFailed(NegotiationFailure)
    /// The server would not sign in with Network Level Authentication, so
    /// the password would have gone to it in the clear inside TLS. Anyone in
    /// the middle whose certificate was accepted could read it; not sent.
    case networkLevelAuthenticationDeclined
    /// TLS could not be set up.
    case tlsFailed(String)
    /// The certificate the server presented was not accepted.
    case certificateRejected

    /// The server did not accept the user name and password. `status` is the
    /// NTSTATUS code it gave, when it gave one.
    case authenticationFailed(status: UInt32?)
    /// The account signed in but may not use Remote Desktop on this computer.
    case accessDenied
    /// The server proved to be someone other than who it said: its answer to
    /// the binding of its key did not check out.
    case serverIdentityMismatch

    /// The server wants the client to take part in licensing, which this
    /// client does not do yet.
    case licensingRequired
    /// The server sent the client to another server, which this client does
    /// not follow yet.
    case redirected

    /// The server ended the session, giving this reason (an `ERRINFO_` code).
    case ended(reason: UInt32)

    /// Why a server can turn down the security offered in negotiation.
    public enum NegotiationFailure: UInt32, Sendable {
        case sslRequired = 1
        case sslNotAllowed = 2
        case sslCertificateNotOnServer = 3
        case inconsistentFlags = 4
        case hybridRequired = 5
        case sslWithUserAuthenticationRequired = 6
        case unknown = 0
    }

    /// Whether asking for the password again could help.
    public var isCredentialProblem: Bool {
        switch self {
        case .authenticationFailed: true
        default: false
        }
    }
}

/// NTSTATUS values a server gives for a failed sign-in.
public enum NTStatus {
    public static let logonFailure: UInt32 = 0xC000_006D
    public static let noSuchUser: UInt32 = 0xC000_0064
    public static let wrongPassword: UInt32 = 0xC000_006A
    public static let accountRestriction: UInt32 = 0xC000_006E
    public static let invalidLogonHours: UInt32 = 0xC000_006F
    public static let invalidWorkstation: UInt32 = 0xC000_0070
    public static let passwordExpired: UInt32 = 0xC000_0071
    public static let accountDisabled: UInt32 = 0xC000_0072
    public static let accountExpired: UInt32 = 0xC000_0193
    public static let accountLockedOut: UInt32 = 0xC000_0234
    public static let passwordMustChange: UInt32 = 0xC000_0224
    public static let logonTypeNotGranted: UInt32 = 0xC000_015B
    public static let trustedRelationshipFailure: UInt32 = 0xC000_018D
}
