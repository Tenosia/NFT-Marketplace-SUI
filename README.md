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

---

## Features

| Feature | Description |
|---------|-------------|
| **NFT Minting** | Create NFTs with name, description, and image URL metadata |
| **Auction Creation** | Start auctions with customizable minimum bid and duration |
| **Competitive Bidding** | Place bids with automatic refund for previous highest bidder |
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
│                             │  - create_auction()            │
│                             │  - place_bid()                 │
│                             │  - end_auction()               │
│                             │  - claim_nft()                 │
└─────────────────────────────┴───────────────────────────────┘
```

**Flow:**
1. Seller mints an NFT via `nft::mint()`
2. Seller creates auction via `auction::create_auction()` (receives AuctionCap)
3. Bidders place bids via `auction::place_bid()`
4. Seller ends auction via `auction::end_auction()` (requires AuctionCap)
5. Winner claims NFT via `auction::claim_nft()`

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

The `nft` module handles NFT creation with customizable metadata.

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

---

### Auction Module

The `auction` module manages the complete auction lifecycle.

#### Struct: Auction

```move
public struct Auction has key {
    id: UID,
    nft: Option<NFT>,           // NFT being auctioned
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

The `AuctionCap` is a capability object that grants the holder permission to end the auction. It is automatically transferred to the auction creator.

#### Functions

| Function | Description | Access |
|----------|-------------|--------|
| `create_auction` | Start a new auction for an NFT | Public entry |
| `place_bid` | Submit a bid on an active auction | Public entry |
| `end_auction` | Conclude the auction (requires AuctionCap) | Public entry |
| `claim_nft` | Winner retrieves the NFT | Public |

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

### 2. Creating an Auction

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

### 3. Placing a Bid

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

### 4. Ending an Auction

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

### 5. Claiming the NFT (Winner Only)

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

| Event | Fields | Emitted When |
|-------|--------|--------------|
| `AuctionCreated` | `auction_id`, `nft_id`, `seller`, `start_price`, `end_time` | New auction is created |
| `BidPlaced` | `auction_id`, `bidder`, `amount` | Valid bid is placed |
| `AuctionEnded` | `auction_id`, `winner`, `final_price` | Auction ends with winner |
| `AuctionEndedNoBids` | `auction_id`, `seller` | Auction ends without bids |
| `NFTClaimed` | `auction_id`, `winner` | Winner claims NFT |

---

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 0 | `ETimeExpired` | Attempted action after auction end time |
| 1 | `ENotOwner` | Caller lacks required AuctionCap |
| 2 | `EAuctionNotEnded` | Action requires auction to be ended |
| 3 | `ENotWinner` | Only winner can claim NFT |
| 4 | `ENFTAlreadyClaimed` | NFT has already been claimed |
| 5 | `EZeroDuration` | Auction duration must be > 0 |
| 6 | `EZeroBid` | Bid amount must be > 0 and > current bid |

---

## Testing

The test suite covers all core functionality and edge cases.

### Run All Tests

```bash
sui move test
```

### Test Coverage

| Test | Description |
|------|-------------|
| `test_mint_nft` | NFT minting with correct metadata |
| `test_transfer_nft` | NFT transfer between addresses |
| `test_create_auction` | Auction creation and sharing |
| `test_place_bid` | Successful bid placement |
| `test_end_auction` | Auction completion with winner |
| `test_end_auction_no_bids` | NFT return when no bids |
| `test_claim_nft` | Winner NFT claim flow |
| `test_min_place_bid` | Rejection of bid below minimum |
| `test_invalid_duration` | Rejection of zero duration |
| `test_end_auction_time` | Rejection of early end attempt |
| `test_invalid_user_claim_nft_error` | Non-winner claim rejection |

### Run Specific Test

```bash
sui move test test_mint_nft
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

This project is open source. See the [LICENSE](LICENSE) file for details.

---

