# NFT Marketplace

Decentralized NFT marketplace with dual payment methods (ETH and ERC20 tokens) supporting listing, bidding, and trading of ERC721 tokens.

## 📋 Overview

This project implements a full-featured NFT marketplace smart contract where users can list NFTs for sale with fixed prices (payable in ETH) or accept bids from buyers (payable in ERC20 tokens). The marketplace charges a configurable fee on transactions and provides complete lifecycle management for NFT trading operations.

## ✨ Features

- ✅ List NFTs for sale with ETH-based pricing
- ✅ Place bids on NFTs using ERC20 tokens
- ✅ Buy listed NFTs directly with ETH
- ✅ Accept bids and receive ERC20 payment
- ✅ Cancel listings and bids
- ✅ Configurable marketplace fees (max 5%)
- ✅ Owner fee withdrawal mechanism
- ✅ Reentrancy protection on all state-changing functions
- ✅ Automated validation of NFT ownership and approvals
- ✅ Events for operation tracking

## 🏗️ Smart Contract Details

### NftMarketplace.sol

Main contract that handles NFT listings, bidding, and sales.

**State Variables:**
- `bidToken`: ERC20 token address used for bidding system
- `fee`: Marketplace fee percentage (0-5%)
- `listings`: Mapping of NFT listings by collection address and token ID
- `biddings`: Mapping of bids by collection address and token ID

**Data Structures:**

```solidity
struct Listing {
    address seller;
    address collectionAddress;
    uint256 tokenId;
    uint256 price;
}

struct Bidding {
    address buyer;
    address collectionAddress;
    uint256 tokenId;
    uint256 price;
}
```

**Main Functions:**

```solidity
function listNft(address _collectionAddress, uint256 _tokenId, uint256 _price) external
```
Creates a new NFT listing. Requires caller to be the NFT owner and have approved the marketplace contract.

```solidity
function cancelList(address _collectionAddress, uint256 _tokenId) external
```
Cancels an existing listing. Only the current NFT owner can cancel.

```solidity
function buyNft(address _collectionAddress, uint256 _tokenId) external payable
```
Purchases a listed NFT with ETH. Transfers payment to seller (minus fees) and NFT to buyer.

```solidity
function bidNft(address _collectionAddress, uint256 _tokenId, uint256 _price) external
```
Places a bid on an NFT using ERC20 tokens. Buyer must not be the current owner.

```solidity
function acceptBid(address _collectionAddress, uint256 _tokenId) external
```
Accepts a bid for the NFT. Transfers ERC20 tokens to seller and NFT to bidder.

```solidity
function cancelBid(address _collectionAddress, uint256 _tokenId) external
```
Cancels an existing bid. Only the original bidder can cancel.

**Owner Functions:**

```solidity
function setFee(uint8 _fee) external onlyOwner
```
Updates the marketplace fee percentage (max 5%).

```solidity
function withdrawFees() external onlyOwner
```
Withdraws accumulated ETH fees to the contract owner.

**View Functions:**

```solidity
function getListing(address _collectionAddress, uint256 _tokenId) external view returns (Listing memory)
```
Returns listing details for a specific NFT.

```solidity
function getBidding(address _collectionAddress, uint256 _tokenId) external view returns (Bidding memory)
```
Returns bidding details for a specific NFT.

## 📝 Events

| Event | Description |
|-------|-------------|
| `NewList(address seller, address collectionAddress, uint256 tokenId, uint256 price)` | Emitted when an NFT is listed |
| `NewBid(address buyer, address collectionAddress, uint256 tokenId, uint256 price)` | Emitted when a bid is placed |
| `NewSale(address buyer, address collectionAddress, uint256 tokenId, uint256 price)` | Emitted when an NFT is purchased |
| `NewAcceptedBid(address seller, address buyer, address collectionAddress, uint256 tokenId, uint256 price)` | Emitted when a bid is accepted |
| `CanceledList(address seller, address collectionAddress, uint256 tokenId)` | Emitted when a listing is canceled |
| `CanceledBid(address buyer, address collectionAddress, uint256 tokenId)` | Emitted when a bid is canceled |

## 🚀 Installation & Setup

### Prerequisites

- [Foundry](https://book.getfoundry.sh/getting-started/installation) installed
- Git installed

### Installation Steps

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd nft-marketplace
   ```

2. **Install dependencies**
   ```bash
   forge install
   ```

3. **Build the project**
   ```bash
   forge build
   ```

4. **Run tests**
   ```bash
   forge test
   ```

## 📖 Usage Guide

### Building

Compile the smart contracts:
```bash
forge build
```

### Testing

Run all tests:
```bash
forge test
```

Run tests with verbosity:
```bash
forge test -vvv
```

Run specific test:
```bash
forge test --match-test testFunctionName
```

Generate gas report:
```bash
forge test --gas-report
```

### Deploying

Deploy to a local testnet (Anvil):
```bash
# Start local node
anvil

# In another terminal, deploy
forge script script/Deploy.s.sol --rpc-url http://localhost:8545 --broadcast
```

Deploy to a live network:
```bash
forge script script/Deploy.s.sol --rpc-url $RPC_URL --broadcast --verify
```

### Local Development

1. **Start local blockchain**
   ```bash
   anvil
   ```

2. **Deploy contracts locally**
   ```bash
   forge script script/Deploy.s.sol --rpc-url http://localhost:8545 --broadcast
   ```

3. **Interact with contracts**
   ```bash
   cast call <CONTRACT_ADDRESS> "getListing(address,uint256)" <COLLECTION> <TOKEN_ID>
   ```

## ⚙️ Configuration

### Constructor Parameters

When deploying the NftMarketplace contract, you need to provide:

- `_bidToken` (address): The ERC20 token contract address used for bidding
- `_fee` (uint8): Initial marketplace fee percentage (0-5)

Example deployment:
```solidity
NftMarketplace marketplace = new NftMarketplace(
    0x..., // ERC20 token address for bidding
    2      // 2% fee
);
```

## 🎨 Metadata Structure

This marketplace is compatible with any ERC721 token. NFT metadata should follow the standard structure:

```json
{
  "name": "NFT Name",
  "description": "NFT Description",
  "image": "ipfs://QmHash/image.png",
  "attributes": [
    {
      "trait_type": "Property",
      "value": "Value"
    }
  ]
}
```

### IPFS Integration

While the marketplace doesn't directly handle metadata, it's recommended to:
- Store NFT metadata on IPFS for decentralization
- Use `ipfs://` URIs in your ERC721 tokenURI implementation
- Pin metadata to ensure availability

## 🛠️ Technology Stack

- **Solidity**: 0.8.30
- **Foundry**: Development framework and testing
- **OpenZeppelin Contracts**: Security standards
  - `Ownable`: Access control
  - `ReentrancyGuard`: Reentrancy protection
  - `IERC721`: NFT interface
  - `IERC20`: Token interface
- **Forge Standard Library**: Testing utilities

## 🔒 Security Considerations

### Important Security Notes

1. **Reentrancy Protection**: All state-changing functions use the `nonReentrant` modifier to prevent reentrancy attacks.

2. **Ownership Verification**: The contract validates NFT ownership at execution time rather than relying on stored data, preventing issues when NFTs are sold through other marketplaces.

3. **Approval Requirements**: Both listing and accepting bids require proper NFT approval to the marketplace contract.

4. **Fee Limitations**: Marketplace fees are capped at 5% to prevent excessive charges.

5. **Zero Address Checks**: The contract checks for zero addresses in listings and bids to prevent invalid operations.

6. **ERC20 Allowance**: When accepting bids, the contract verifies both allowance and balance before attempting transfer.

### Known Considerations

- **Single Bid Per NFT**: Only one bid can exist per NFT at a time. New bids overwrite previous ones.
- **Fee Bug in buyNft**: Lines 163-164 send fees to seller instead of contract owner (should be fixed).
- **No Partial Refunds**: If a bid is overwritten, the previous bidder doesn't receive notification.

### Best Practices for Users

- Always approve the marketplace contract before listing NFTs
- Ensure sufficient ERC20 token balance and allowance when bidding
- Cancel old listings when transferring NFTs outside the marketplace
- Verify listing/bid details before executing transactions

### Recommended Audits

Before deploying to mainnet:
- Conduct professional smart contract audit
- Perform extensive testing on testnets
- Consider bug bounty program
- Implement emergency pause mechanism for critical issues

## 📄 License

LGPL-3.0-only

---

**Note**: This is experimental software. Use at your own risk. Always perform thorough testing and auditing before deploying to production environments.
