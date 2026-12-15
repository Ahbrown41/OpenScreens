import Foundation
import RDP
import Security

/// What to tell someone when an RDP connection does not work, or ends.
enum RDPMessages {

    static func signInFailure(status: UInt32?) -> String {
        switch status {
        case NTStatus.passwordExpired, NTStatus.passwordMustChange:
            String(localized: "The password has expired. Change it on the computer itself, then connect again.")
        case NTStatus.accountLockedOut:
            String(localized: "The account is locked after too many attempts. Try again later.")
        case NTStatus.accountDisabled, NTStatus.accountExpired, NTStatus.accountRestriction,
             NTStatus.invalidLogonHours, NTStatus.invalidWorkstation, NTStatus.logonTypeNotGranted:
            String(localized: "Windows did not let this account sign in from here. It may be turned off, have expired, or be limited to certain hours or computers.")
        default:
            String(localized: "The user name or password was not accepted.")
        }
    }

    static var accessDenied: String {
        String(localized: "The account signed in, but it may not use Remote Desktop on this computer. Add it to the Remote Desktop Users group there, or use an administrator's account.")
    }

    static var certificateRejected: String {
        String(localized: "The computer's certificate was not accepted.")
    }

    static func describe(_ error: RDPError) -> String {
        switch error {
        case .negotiationFailed(.sslNotAllowed):
            return String(localized: "The computer only offers the old Remote Desktop security, which anyone on the network could read. Turn on Network Level Authentication for Remote Desktop on it.")
        case .negotiationFailed:
            return String(localized: "The computer turned down the security OpenScreens offered.")
        case .networkLevelAuthenticationDeclined:
            return String(localized: "The computer would not use Network Level Authentication, so OpenScreens did not send it the password: anyone intercepting the connection could have read it. Turn on Network Level Authentication for Remote Desktop on the computer.")
        case .tlsFailed(let detail):
            return String(localized: "A protected connection to the computer could not be set up. \(detail)")
        case .serverIdentityMismatch:
            return String(localized: "The computer could not prove it holds the key of its own certificate. Someone may be intercepting the connection.")
        case .licensingRequired:
            return String(localized: "This computer asks for a Remote Desktop licence, which OpenScreens cannot present yet. Windows that is not a Remote Desktop server needs none.")
        case .redirected:
            return String(localized: "The computer passed the connection on to another server, which OpenScreens cannot follow yet.")
        case .ended(let reason):
            return endReason(reason) ?? String(localized: "The computer ended the session (code \(String(format: "0x%X", reason))).")
        case .truncated(let detail), .malformed(let detail), .unsupported(let detail):
            return String(localized: "The computer sent something OpenScreens could not read: \(detail).")
        case .authenticationFailed(let status):
            return signInFailure(status: status)
        case .accessDenied:
            return accessDenied
        case .certificateRejected:
            return certificateRejected
        case .connectionClosed:
            return String(localized: "The computer closed the connection.")
        case .timedOut:
            return String(localized: "The computer did not answer. Check that it is awake and reachable from this network.")
        }
    }

    /// The ends of a session that someone chose, worded for whoever was
    /// using it. Nil for ends that are faults.
    static func endReason(_ code: UInt32) -> String? {
        switch code {
        case 0x01:
            String(localized: "The session was disconnected on the computer.")
        case 0x02:
            String(localized: "The session was signed out on the computer.")
        case 0x03:
            String(localized: "The session ended because it was idle for too long.")
        case 0x04:
            String(localized: "The session ended because nobody signed in in time.")
        case 0x05:
            String(localized: "Someone else connected to this session, here or from another device.")
        case 0x07:
            String(localized: "The computer turned the connection down.")
        case 0x09:
            String(localized: "This account may not use Remote Desktop on this computer.")
        case 0x0B:
            String(localized: "The session was disconnected from inside Windows.")
        case 0x0C:
            String(localized: "You signed out of Windows.")
        default:
            nil
        }
    }

    /// Whether a session that ended this way was ended on purpose, and must
    /// not be reconnected.
    static func isDeliberateEnd(_ code: UInt32) -> Bool {
        [0x01, 0x02, 0x03, 0x04, 0x05, 0x07, 0x09, 0x0B, 0x0C].contains(code)
    }
}

/// Whether the system trusts a certificate chain for a host name, as it
/// would for a website: an RDP server whose certificate the organisation's
/// own authority signed needs no question.
enum SystemTrust {
    static func trusts(chain: [Data], host: String) -> Bool {
        let certificates = chain.compactMap { SecCertificateCreateWithData(nil, $0 as CFData) }
        guard !certificates.isEmpty, certificates.count == chain.count else { return false }
        var trust: SecTrust?
        guard SecTrustCreateWithCertificates(
            certificates as CFArray, SecPolicyCreateSSL(true, host as CFString), &trust) == errSecSuccess,
            let trust else { return false }
        return SecTrustEvaluateWithError(trust, nil)
    }
}
