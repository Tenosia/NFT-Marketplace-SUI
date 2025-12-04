# NFT Auction Smart Contract for Sui Blockchain

A decentralized NFT auction system built on the Sui blockchain using the Move programming language. This package enables users to mint NFTs, create time-bound auctions, place bids, and securely transfer ownership to winning bidders.

---

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Architecture](#architecture)
- [Project Structure](#project-structure)
- [Prerequisites](#prerequisites)
- [Installation](#installation)
- [Module Reference](#module-reference)
  - [NFT Module](#nft-module)
  - [Auction Module](#auction-module)
- [Usage Guide](#usage-guide)
- [Events](#events)
- [Error Codes](#error-codes)
- [Testing](#testing)
- [Deployment](#deployment)
- [Contributing](#contributing)
- [License](#license)

---

## Overview

This smart contract package provides a complete NFT auction solution on Sui. Sellers can mint NFTs with custom metadata, create auctions with minimum bid requirements and time limits, and automatically receive payment when auctions conclude. Bidders compete in real-time, with automatic refunds for outbid participants.

**Key Highlights:**
- Secure, trustless auction mechanism
- Automatic bid refund system
- Time-based auction expiration using Sui's Clock
- Capability-based access control for auction management
- Comprehensive event emission for off-chain tracking
- Input validation and error handling
- Auction cancellation support

---

## Features

| Feature | Description |
|---------|-------------|
| **NFT Minting** | Create NFTs with name, description, and image URL metadata |
| **NFT Transfer** | Transfer NFTs between addresses |
| **NFT Burn** | Permanently destroy NFTs |
| **Metadata Update** | Update NFT name, description, and image URL |
| **Auction Creation** | Start auctions with customizable minimum bid and duration |
| **Competitive Bidding** | Place bids with automatic refund for previous highest bidder |
| **Auction Cancellation** | Cancel auctions before any bids are placed |
| **Secure Settlement** | Funds transferred to seller upon auction completion |
| **NFT Return** | NFT automatically returned to seller if no bids placed |
| **Winner Claiming** | Auction winner can claim NFT after auction ends |
| **Event Tracking** | On-chain events for all major actions |

---

## Architecture

The system consists of two main modules working together:

```
┌─────────────────────────────────────────────────────────────┐
│                      nft_auction Package                     │
├─────────────────────────────┬───────────────────────────────┤
│         nft Module          │        auction Module          │
├─────────────────────────────┼───────────────────────────────┤
│  - NFT struct               │  - Auction struct              │
│  - mint()                   │  - AuctionCap struct           │
│  - transfer_nft()           │  - create_auction()            │
│  - burn()                   │  - place_bid()                 │
│  - update_metadata()        │  - end_auction()               │
│                             │  - claim_nft()                 │
│                             │  - cancel_auction()            │
└─────────────────────────────┴───────────────────────────────┘
```

**Auction Flow:**
1. Seller mints an NFT via `nft::mint()`
2. Seller creates auction via `auction::create_auction()` (receives AuctionCap)
3. Bidders place bids via `auction::place_bid()` (previous bidder auto-refunded)
4. Seller ends auction via `auction::end_auction()` (requires AuctionCap)
5. Winner claims NFT via `auction::claim_nft()`

**Alternative Flows:**
- Seller can cancel auction via `auction::cancel_auction()` (only if no bids)
- If no bids placed, NFT returns to seller when auction ends

---

## Project Structure

```
Sui-Nft-auction/
├── Move.toml                    # Package manifest and dependencies
├── Move.lock                    # Dependency lock file
├── sources/
│   ├── nft.move                 # NFT creation and management
│   └── auction.move             # Auction logic and bidding system
├── tests/
│   └── nft_auction_tests.move   # Comprehensive test suite
├── LICENSE
└── README.md
```

---

## Prerequisites

Before getting started, ensure you have the following installed:

- **Sui CLI** (v1.0.0 or later) - [Installation Guide](https://docs.sui.io/build/install)
- **Git** - [Download](https://git-scm.com/downloads)

Verify your installation:

```bash
sui --version
```

---

## Installation

1. **Clone the repository:**

```bash
git clone https://github.com/bitfancy/Sui-Nft-auction.git
cd Sui-Nft-auction
```

2. **Build the project:**

```bash
sui move build
```

3. **Run tests to verify setup:**

```bash
sui move test
```

---

## Module Reference

### NFT Module

The `nft` module handles NFT creation, transfer, burning, and metadata management.

#### Struct: NFT

```move
public struct NFT has key, store {
    id: UID,
    name: String,
    description: String,
    image_url: String,
}
```

#### Functions

| Function | Description | Parameters |
|----------|-------------|------------|
| `mint` | Creates a new NFT and transfers to caller | `name`, `description`, `image_url`, `ctx` |
| `transfer_nft` | Transfers NFT to another address | `nft`, `recipient`, `ctx` |
| `burn` | Permanently destroys an NFT | `nft`, `ctx` |
| `update_metadata` | Updates NFT metadata | `nft`, `new_name`, `new_description`, `new_image_url` |

#### Getter Functions

| Function | Returns |
|----------|---------|
| `name(&NFT)` | `&String` - NFT name |
| `description(&NFT)` | `&String` - NFT description |
| `image_url(&NFT)` | `&String` - NFT image URL |
| `id(&NFT)` | `ID` - NFT object ID |

---

### Auction Module

The `auction` module manages the complete auction lifecycle.

#### Struct: Auction

```move
public struct Auction has key {
    id: UID,
    nft: Option<NFT>,           // NFT being auctioned (None after claimed)
    seller: address,            // Auction creator
    highest_bidder: address,    // Current winning bidder
    current_bid: u64,           // Highest bid amount
    min_bid: u64,               // Minimum acceptable bid
    end_time: u64,              // Auction end time (ms)
    coin_balance: Balance<SUI>, // Held bid funds
    auction_ended: bool,        // Auction status flag
}
```

#### Struct: AuctionCap

```move
public struct AuctionCap has key, store {
    id: UID,
    `for`: ID   // ID of the associated Auction
}
```

The `AuctionCap` is a capability object that grants the holder permission to end or cancel the auction. It is automatically transferred to the auction creator.

#### Entry Functions

| Function | Description | Access Control |
|----------|-------------|----------------|
| `create_auction` | Start a new auction for an NFT | Any NFT owner |
| `place_bid` | Submit a bid on an active auction | Anyone (except seller) |
| `end_auction` | Conclude the auction after end time | AuctionCap holder |
| `claim_nft` | Winner retrieves the NFT | Highest bidder only |
| `cancel_auction` | Cancel auction before any bids | AuctionCap holder |

#### Getter Functions

| Function | Returns |
|----------|---------|
| `current_bid(&Auction)` | `u64` - Current highest bid |
| `highest_bidder(&Auction)` | `address` - Winning bidder |
| `auction_ended(&Auction)` | `bool` - Ended status |
| `seller(&Auction)` | `address` - Seller address |
| `min_bid(&Auction)` | `u64` - Minimum bid |
| `end_time(&Auction)` | `u64` - End timestamp |
| `has_nft(&Auction)` | `bool` - NFT still present |
| `balance(&Auction)` | `u64` - Current balance |
| `has_bids(&Auction)` | `bool` - Has received bids |
| `cap_for(&AuctionCap)` | `ID` - Associated auction ID |

---

## Usage Guide

### 1. Minting an NFT

```move
nft::mint(
    b"My NFT",                           // name
    b"A unique digital collectible",     // description  
    b"https://example.com/image.png",    // image_url
    ctx
);
```

### 2. Transferring an NFT

```move
nft::transfer_nft(
    nft,            // NFT object
    recipient,      // Recipient address
    ctx
);
```

### 3. Burning an NFT

```move
nft::burn(nft, ctx);
```

### 4. Creating an Auction

```move
// Duration is in milliseconds (e.g., 3600000 = 1 hour)
auction::create_auction(
    nft,        // NFT object to auction
    100,        // Minimum bid in MIST (1 SUI = 10^9 MIST)
    3600000,    // Duration: 1 hour
    &clock,     // Sui Clock object
    ctx
);
// Caller receives an AuctionCap for managing this auction
```

### 5. Placing a Bid

```move
// Bid must be greater than current_bid
auction::place_bid(
    &mut auction,   // Shared Auction object
    &clock,         // Sui Clock object
    &mut coin,      // Coin<SUI> with bid amount
    ctx
);
// Previous highest bidder is automatically refunded
```

### 6. Cancelling an Auction (No Bids Only)

```move
auction::cancel_auction(
    cap,            // AuctionCap (consumed)
    &mut auction,   // Shared Auction object
    ctx
);
// NFT returned to seller, AuctionCap destroyed
```

### 7. Ending an Auction

```move
// Can only be called after end_time has passed
auction::end_auction(
    &cap,           // AuctionCap (proves ownership)
    &mut auction,   // Shared Auction object
    &clock,         // Sui Clock object
    ctx
);
// If bids exist: funds transferred to seller
// If no bids: NFT returned to seller
```

### 8. Claiming the NFT (Winner Only)

```move
auction::claim_nft(
    &mut auction,   // Shared Auction object
    ctx
);
// NFT transferred to highest_bidder
```

---

## Events

The contract emits events for all major actions, enabling off-chain tracking and indexing.

### NFT Module Events

| Event | Fields | Emitted When |
|-------|--------|--------------|
| `NFTMinted` | `nft_id`, `name`, `creator` | New NFT is minted |
| `NFTTransferred` | `nft_id`, `from`, `to` | NFT is transferred |
| `NFTBurned` | `nft_id`, `owner` | NFT is burned |

### Auction Module Events

| Event | Fields | Emitted When |
|-------|--------|--------------|
| `AuctionCreated` | `auction_id`, `nft_id`, `seller`, `min_bid`, `end_time` | New auction is created |
| `BidPlaced` | `auction_id`, `bidder`, `amount`, `previous_bidder`, `previous_bid` | Valid bid is placed |
| `AuctionEnded` | `auction_id`, `winner`, `final_price` | Auction ends with winner |
| `AuctionEndedNoBids` | `auction_id`, `seller` | Auction ends without bids |
| `AuctionCancelled` | `auction_id`, `seller` | Auction is cancelled |
| `NFTClaimed` | `auction_id`, `winner`, `nft_id` | Winner claims NFT |

---

## Error Codes

### NFT Module Errors

| Code | Constant | Description |
|------|----------|-------------|
| 0 | `EEmptyName` | NFT name cannot be empty |
| 1 | `EEmptyDescription` | NFT description cannot be empty |

### Auction Module Errors

| Code | Constant | Description |
|------|----------|-------------|
| 0 | `EAuctionExpired` | Attempted action after auction end time |
| 1 | `ENotOwner` | Caller lacks required AuctionCap |
| 2 | `EAuctionNotEnded` | Action requires auction to be ended |
| 3 | `ENotWinner` | Only winner can claim NFT |
| 4 | `ENFTAlreadyClaimed` | NFT has already been claimed |
| 5 | `EZeroDuration` | Auction duration must be > 0 |
| 6 | `EBidTooLow` | Bid must be > current bid |
| 7 | `EZeroMinBid` | Minimum bid must be > 0 |
| 8 | `EAuctionAlreadyEnded` | Auction has already ended |
| 9 | `EAuctionHasBids` | Cannot cancel auction with bids |
| 10 | `ESellerCannotBid` | Seller cannot bid on own auction |

---

## Testing

The test suite covers all core functionality and edge cases with 20+ test cases.

### Run All Tests

```bash
sui move test
```

### Test Coverage

#### NFT Module Tests

| Test | Description |
|------|-------------|
| `test_mint_nft` | NFT minting with correct metadata |
| `test_transfer_nft` | NFT transfer between addresses |
| `test_burn_nft` | NFT burn functionality |
| `test_update_nft_metadata` | Metadata update functionality |
| `test_mint_empty_name_fails` | Rejection of empty name |
| `test_mint_empty_description_fails` | Rejection of empty description |

#### Auction Creation Tests

| Test | Description |
|------|-------------|
| `test_create_auction` | Auction creation and AuctionCap issuance |
| `test_create_auction_zero_min_bid_fails` | Rejection of zero minimum bid |
| `test_create_auction_zero_duration_fails` | Rejection of zero duration |

#### Bidding Tests

| Test | Description |
|------|-------------|
| `test_place_bid` | Successful bid placement |
| `test_multiple_bids_with_refund` | Multiple bids with auto-refund |
| `test_bid_too_low_fails` | Rejection of bid below current |
| `test_bid_after_expiry_fails` | Rejection of bid after end time |
| `test_seller_cannot_bid` | Seller cannot bid on own auction |

#### Auction End Tests

| Test | Description |
|------|-------------|
| `test_end_auction_with_winner` | Auction completion with winner |
| `test_end_auction_no_bids` | NFT return when no bids |
| `test_end_auction_early_fails` | Rejection of early end attempt |

#### NFT Claim Tests

| Test | Description |
|------|-------------|
| `test_claim_nft` | Winner NFT claim flow |
| `test_non_winner_claim_fails` | Non-winner claim rejection |
| `test_claim_before_end_fails` | Claim before auction ends fails |

#### Cancellation Tests

| Test | Description |
|------|-------------|
| `test_cancel_auction` | Auction cancellation without bids |
| `test_cancel_auction_with_bids_fails` | Cannot cancel with existing bids |

#### Integration Tests

| Test | Description |
|------|-------------|
| `test_full_auction_flow` | Complete auction lifecycle test |

### Run Specific Test

```bash
sui move test test_mint_nft
```

### Run Tests with Verbose Output

```bash
sui move test --verbose
```

---

## Deployment

### Deploy to Testnet

1. **Configure Sui CLI for testnet:**

```bash
sui client switch --env testnet
```

2. **Ensure you have testnet SUI:**

```bash
sui client faucet
```

3. **Build and publish:**

```bash
sui move build
sui client publish --gas-budget 100000000
```

4. **Note the Package ID** from the output - you'll need this to interact with the deployed contract.

### Deploy to Mainnet

```bash
sui client switch --env mainnet
sui client publish --gas-budget 100000000
```

### Interacting with Deployed Contract

You can interact with the deployed contract using:

- **Sui CLI** - Direct function calls
- **Sui TypeScript SDK** - For dApp integration
- **Suiscan** - Web interface at [suiscan.xyz](https://suiscan.xyz)

---

## Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

### Guidelines

- Follow Move best practices and conventions
- Add tests for new functionality
- Update documentation as needed
- Ensure all tests pass before submitting

---

## License

This project is licensed under the MIT License. See the [LICENSE](LICENSE) file for details.
