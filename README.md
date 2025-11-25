# mediaFlow

A decentralized content ownership and monetization platform for social media creators on the Stacks blockchain. mediaFlow enables creators to mint NFT-based content ownership tokens for their social media posts, manage monetization rights, grant derivative licenses, and control access to their content.

## Overview

mediaFlow transforms social media content into verifiable digital assets by creating NFT-based content tokens. Creators can monetize their work, grant derivative rights, track earnings, and maintain full control over how their content is used and distributed.

## Features

### Content Ownership
- Mint NFT-based content ownership tokens for social media posts
- Store content metadata including URI, hash, and creator information
- Immutable proof of content creation and ownership
- Transfer ownership with full NFT compliance

### Monetization Management
- Enable monetization for content tokens with custom pricing
- List content for sale on the marketplace
- Configure royalty percentages for secondary sales (up to 50%)
- Automatic revenue distribution with platform fees
- Track creator earnings across all sales

### Derivative Rights
- Grant derivative licenses to specific users
- Multiple license types support (commercial, non-commercial, etc.)
- Revoke derivative licenses when needed
- Control who can create derivative works from original content

### Access Control
- Grant temporary or permanent access rights to users
- Configure view and derivative permissions separately
- Set expiration times for time-limited access
- Verify access validity based on current block height

### Platform Features
- 5% default platform fee (configurable up to 20%)
- Automated payment distribution to sellers and platform
- Comprehensive earnings tracking for creators
- Read-only functions for querying all contract state

## Technical Specifications

### Blockchain
- **Platform**: Stacks Blockchain
- **Language**: Clarity
- **Clarity Version**: 3
- **Token Standard**: Non-Fungible Token (NFT)

### Smart Contract Details
- **Contract Name**: mediaFlow
- **Version**: 1.0.0
- **Token Type**: content-token (NFT)
- **Default Platform Fee**: 5%
- **Maximum Royalty**: 50%
- **Maximum Platform Fee**: 20%

### Data Structures

#### Content Metadata
```clarity
{
  creator: principal,
  content-uri: (string-ascii 256),
  content-hash: (buff 32),
  created-at: uint,
  monetization-enabled: bool,
  derivative-rights-enabled: bool
}
```

#### Monetization Settings
```clarity
{
  price: uint,
  for-sale: bool,
  royalty-percent: uint
}
```

#### Derivative Licenses
```clarity
{
  granted-at: uint,
  license-type: (string-ascii 50),
  active: bool
}
```

#### Access Rights
```clarity
{
  can-view: bool,
  can-derive: bool,
  expires-at: (optional uint)
}
```

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for testnet/mainnet interactions

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd mediaFlow
```

2. Navigate to the contract directory:
```bash
cd mediaFlow_contract
```

3. Install dependencies:
```bash
npm install
```

4. Check the contract:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Minting Content

```clarity
;; Mint a new content token
(contract-call? .mediaFlow mint-content
  "ipfs://QmXxxx..."
  0x1234567890abcdef...)
```

### Enabling Monetization

```clarity
;; Enable monetization with price and royalty
(contract-call? .mediaFlow enable-monetization
  u1          ;; token-id
  u1000000    ;; price in microSTX
  u10)        ;; 10% royalty
```

### Purchasing Content

```clarity
;; Purchase a content token
(contract-call? .mediaFlow purchase-content u1)
```

### Granting Derivative License

```clarity
;; First enable derivative rights
(contract-call? .mediaFlow enable-derivative-rights u1)

;; Then grant license to a user
(contract-call? .mediaFlow grant-derivative-license
  u1
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
  "commercial")
```

### Granting Temporary Access

```clarity
;; Grant access for 144 blocks (approximately 24 hours)
(contract-call? .mediaFlow grant-access
  u1
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
  true    ;; can-derive
  (some u144))  ;; expires after 144 blocks
```

### Transferring Content

```clarity
;; Transfer content token to another user
(contract-call? .mediaFlow transfer
  u1
  tx-sender
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions Documentation

### Public Functions

#### mint-content
```clarity
(mint-content (content-uri (string-ascii 256)) (content-hash (buff 32)))
```
Mints a new content ownership token with specified URI and hash.

**Parameters:**
- `content-uri`: URI pointing to the content (e.g., IPFS link)
- `content-hash`: SHA-256 hash of the content for verification

**Returns:** `(response uint uint)` - Token ID on success

**Errors:**
- `err-token-exists` (u102): Token already exists

---

#### enable-monetization
```clarity
(enable-monetization (token-id uint) (price uint) (royalty-percent uint))
```
Enables monetization for a content token with pricing and royalty settings.

**Parameters:**
- `token-id`: ID of the content token
- `price`: Sale price in microSTX
- `royalty-percent`: Royalty percentage for secondary sales (max 50%)

**Returns:** `(response bool uint)`

**Errors:**
- `err-not-token-owner` (u101): Caller is not the token owner
- `err-token-not-found` (u103): Token does not exist
- `err-invalid-price` (u105): Invalid price or royalty percentage

---

#### purchase-content
```clarity
(purchase-content (token-id uint))
```
Purchases a content token that is listed for sale.

**Parameters:**
- `token-id`: ID of the content token to purchase

**Returns:** `(response bool uint)`

**Errors:**
- `err-not-for-sale` (u108): Token is not listed for sale
- `err-not-token-owner` (u101): Buyer cannot be the current owner
- `err-token-not-found` (u103): Token does not exist

**Effects:**
- Transfers STX from buyer to seller (minus platform fee)
- Transfers platform fee to contract owner
- Transfers NFT ownership to buyer
- Updates seller earnings
- Marks token as not for sale

---

#### grant-derivative-license
```clarity
(grant-derivative-license (token-id uint) (licensee principal) (license-type (string-ascii 50)))
```
Grants derivative rights license to a specific user.

**Parameters:**
- `token-id`: ID of the content token
- `licensee`: Principal receiving the license
- `license-type`: Type of license (e.g., "commercial", "non-commercial")

**Returns:** `(response bool uint)`

**Errors:**
- `err-not-token-owner` (u101): Caller is not the token owner
- `err-unauthorized` (u104): Derivative rights not enabled
- `err-token-not-found` (u103): Token does not exist

---

#### revoke-derivative-license
```clarity
(revoke-derivative-license (token-id uint) (licensee principal))
```
Revokes a previously granted derivative license.

**Parameters:**
- `token-id`: ID of the content token
- `licensee`: Principal whose license to revoke

**Returns:** `(response bool uint)`

**Errors:**
- `err-not-token-owner` (u101): Caller is not the token owner
- `err-token-not-found` (u103): Token or license does not exist

---

#### enable-derivative-rights
```clarity
(enable-derivative-rights (token-id uint))
```
Enables derivative rights for a content token.

**Parameters:**
- `token-id`: ID of the content token

**Returns:** `(response bool uint)`

**Errors:**
- `err-not-token-owner` (u101): Caller is not the token owner
- `err-token-not-found` (u103): Token does not exist

---

#### grant-access
```clarity
(grant-access (token-id uint) (user principal) (can-derive bool) (duration (optional uint)))
```
Grants temporary or permanent access rights to a user.

**Parameters:**
- `token-id`: ID of the content token
- `user`: Principal receiving access
- `can-derive`: Whether user can create derivatives
- `duration`: Optional duration in blocks (none for permanent)

**Returns:** `(response bool uint)`

**Errors:**
- `err-not-token-owner` (u101): Caller is not the token owner
- `err-token-not-found` (u103): Token does not exist

---

#### update-price
```clarity
(update-price (token-id uint) (new-price uint) (for-sale bool))
```
Updates the price and sale status of a content token.

**Parameters:**
- `token-id`: ID of the content token
- `new-price`: New price in microSTX
- `for-sale`: Whether token should be listed for sale

**Returns:** `(response bool uint)`

**Errors:**
- `err-not-token-owner` (u101): Caller is not the token owner
- `err-token-not-found` (u103): Token does not exist

---

#### transfer
```clarity
(transfer (token-id uint) (sender principal) (recipient principal))
```
Transfers a content token to another user.

**Parameters:**
- `token-id`: ID of the content token
- `sender`: Current owner (must be tx-sender)
- `recipient`: New owner

**Returns:** `(response bool uint)`

**Errors:**
- `err-not-token-owner` (u101): Sender is not the token owner

---

#### set-platform-fee
```clarity
(set-platform-fee (new-fee uint))
```
Updates the platform fee percentage (contract owner only).

**Parameters:**
- `new-fee`: New fee percentage (max 20%)

**Returns:** `(response bool uint)`

**Errors:**
- `err-owner-only` (u100): Caller is not the contract owner
- `err-invalid-price` (u105): Fee exceeds maximum (20%)

---

### Read-Only Functions

#### get-token-uri
```clarity
(get-token-uri (token-id uint))
```
Returns the content URI for a token.

**Returns:** `(response (optional (string-ascii 256)) uint)`

---

#### get-owner
```clarity
(get-owner (token-id uint))
```
Returns the owner of a content token.

**Returns:** `(response (optional principal) uint)`

---

#### get-last-token-id
```clarity
(get-last-token-id)
```
Returns the ID of the last minted token.

**Returns:** `(response uint uint)`

---

#### get-content-metadata
```clarity
(get-content-metadata (token-id uint))
```
Returns complete metadata for a content token.

**Returns:** `(response (optional metadata-tuple) uint)`

---

#### get-monetization-settings
```clarity
(get-monetization-settings (token-id uint))
```
Returns monetization settings for a content token.

**Returns:** `(response (optional settings-tuple) uint)`

---

#### has-derivative-license
```clarity
(has-derivative-license (token-id uint) (user principal))
```
Checks if a user has an active derivative license.

**Returns:** `(response bool uint)`

---

#### get-access-rights
```clarity
(get-access-rights (token-id uint) (user principal))
```
Returns access rights for a specific user and token.

**Returns:** `(response (optional rights-tuple) uint)`

---

#### is-access-valid
```clarity
(is-access-valid (token-id uint) (user principal))
```
Checks if a user's access rights are still valid (not expired).

**Returns:** `(response bool uint)`

---

#### get-creator-earnings
```clarity
(get-creator-earnings (creator principal))
```
Returns total earnings for a creator.

**Returns:** `(response uint uint)`

---

#### get-platform-fee
```clarity
(get-platform-fee)
```
Returns the current platform fee percentage.

**Returns:** `(response uint uint)`

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy and interact with the contract in the REPL:
```clarity
(contract-call? .mediaFlow mint-content "ipfs://..." 0x...)
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Generate a deployment plan:
```bash
clarinet deployment generate --testnet
```

3. Deploy to testnet:
```bash
clarinet deployment apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml`

2. Uncomment the NFT trait implementation in the contract (line 8)

3. Generate mainnet deployment plan:
```bash
clarinet deployment generate --mainnet
```

4. Carefully review the deployment plan

5. Deploy to mainnet:
```bash
clarinet deployment apply -p deployments/default.mainnet-plan.yaml
```

### Post-Deployment

1. Verify contract on Stacks Explorer
2. Test all critical functions on testnet before mainnet
3. Configure platform fee if different from default (5%)
4. Document the deployed contract address
5. Update frontend/dApp with contract address

## Security Notes

### Best Practices

1. **Ownership Verification**: All state-changing functions verify token ownership before execution
2. **Price Validation**: Prices and percentages are validated against reasonable limits
3. **Access Control**: Contract owner functions are protected with owner-only assertions
4. **Payment Safety**: STX transfers are executed before state changes to prevent reentrancy
5. **Immutable Content**: Content hashes ensure content integrity and prevent tampering

### Security Considerations

1. **Platform Fee Limits**: Maximum platform fee capped at 20% to prevent excessive charges
2. **Royalty Limits**: Maximum royalty percentage capped at 50% for secondary sales
3. **Access Expiration**: Time-based access control uses block height for expiration
4. **License Revocation**: Token owners can revoke derivative licenses at any time
5. **Transfer Restrictions**: Buyers cannot purchase their own content tokens

### Audit Recommendations

Before mainnet deployment, consider:
- Independent smart contract audit
- Comprehensive test coverage for all edge cases
- Stress testing with high transaction volumes
- Frontend security review for wallet integration
- Review of content hash generation and verification

### Known Limitations

1. **Content Storage**: Content is stored off-chain (IPFS/Arweave), only URI and hash on-chain
2. **Price Oracle**: No external price oracle integration for USD pricing
3. **Batch Operations**: No built-in support for batch minting or transfers
4. **Upgrade Path**: Contract is immutable once deployed
5. **Gas Costs**: Complex operations may have higher transaction fees

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-token-owner | Caller is not the token owner |
| u102 | err-token-exists | Token ID already exists |
| u103 | err-token-not-found | Token ID does not exist |
| u104 | err-unauthorized | Unauthorized operation |
| u105 | err-invalid-price | Invalid price or percentage value |
| u106 | err-transfer-failed | STX transfer failed |
| u107 | err-already-licensed | License already granted |
| u108 | err-not-for-sale | Token is not listed for sale |

## Project Structure

```
mediaFlow/
├── README.md
└── mediaFlow_contract/
    ├── Clarinet.toml
    ├── package.json
    ├── tsconfig.json
    ├── contracts/
    │   └── mediaFlow.clar
    ├── settings/
    │   ├── Devnet.toml
    │   ├── Testnet.toml
    │   └── Mainnet.toml
    └── .vscode/
        ├── settings.json
        └── tasks.json
```

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with detailed description

## License

This project is released under the MIT License. See LICENSE file for details.

## Support

For questions, issues, or feature requests:
- Open an issue on GitHub
- Review existing documentation
- Check Clarity language documentation: https://docs.stacks.co/clarity

## Acknowledgments

Built with:
- Stacks Blockchain
- Clarity Smart Contract Language
- Clarinet Development Tool
- Hiro Platform Tools
