## Overview

This PR introduces the registry-verifier contract, a core component of the transparent registry system that enables cryptographic claim verification and signature validation with privacy-preserving features.

## Changes

### Registry Verifier Contract

Added comprehensive claim and signature verification system with the following capabilities:

**Core Features:**
- Claim registration with expiry management
- Cryptographic signature verification
- Authorized verifier system
- Claim revocation mechanism
- Subject-based claim indexing

**Data Structures:**
- Claims map with issuer, subject, hash, timestamp, and verification status
- Signatures map for multi-party validation
- Verifiers map for access control
- Subject claim tracking for efficient lookups

**Public Functions:**
- `register-claim` - Register new claims with expiry
- `verify-claim` - Verify claims by authorized verifiers
- `revoke-claim` - Revoke claims by issuer or owner
- `add-signature` - Attach signatures to claims
- `invalidate-signature` - Invalidate signatures
- `add-verifier` - Authorize new verifiers (owner only)
- `remove-verifier` - Revoke verifier authorization (owner only)
- `toggle-registry` - Enable/disable registry (owner only)

**Read-Only Functions:**
- `get-claim` - Retrieve claim details
- `get-signature` - Retrieve signature details
- `is-verifier` - Check verifier authorization
- `is-claim-valid` - Validate claim status
- `get-claim-count` - Get subject claim count
- `get-subject-claim` - Retrieve subject claims by index

## Technical Details

- Contract size: 255 lines
- Error handling: 7 custom error codes
- Access control: Owner and verifier-based permissions
- State management: Registry activation toggle
- Nonce system: Auto-incrementing claim IDs

## Testing

Contract passes `clarinet check` with syntax validation complete.

## Security Considerations

- Owner-only functions protected by assertions
- Verifier authorization required for claim verification
- Revoked claims cannot be signed or verified
- Expired claims automatically invalidated
- Signature invalidation supports multiple authorization levels
