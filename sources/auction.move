/// Auction Module - Manages NFT auctions with bidding functionality
/// Supports creating auctions, placing bids, ending auctions, and claiming NFTs
module nft_auction::auction {

    use sui::balance::{Self, Balance};
    use sui::coin::{Self, Coin};
    use sui::sui::SUI;
    use sui::clock::{Self, Clock};
    use sui::event;
    use nft_auction::nft::NFT;

    // ======== Error Constants ========

    /// Attempted action after auction end time
    const EAuctionExpired: u64 = 0;
    /// Caller lacks required AuctionCap
    const ENotOwner: u64 = 1;
    /// Action requires auction to be ended
    const EAuctionNotEnded: u64 = 2;
    /// Only winner can claim NFT
    const ENotWinner: u64 = 3;
    /// NFT has already been claimed
    const ENFTAlreadyClaimed: u64 = 4;
    /// Auction duration must be > 0
    const EZeroDuration: u64 = 5;
    /// Bid amount must be > current bid
    const EBidTooLow: u64 = 6;
    /// Minimum bid must be > 0
    const EZeroMinBid: u64 = 7;
    /// Auction has already ended
    const EAuctionAlreadyEnded: u64 = 8;
    /// Cannot cancel auction with existing bids
    const EAuctionHasBids: u64 = 9;
    /// Seller cannot bid on own auction
    const ESellerCannotBid: u64 = 10;

    // ======== Structs ========

    /// Main auction object holding all auction state
    public struct Auction has key {
        id: UID,
        /// NFT being auctioned (None after claimed)
        nft: Option<NFT>,
        /// Address of the auction creator/seller
        seller: address,
        /// Address of the current highest bidder
        highest_bidder: address,
        /// Current highest bid amount
        current_bid: u64,
        /// Minimum acceptable bid
        min_bid: u64,
        /// Auction end time in milliseconds
        end_time: u64,
        /// Balance holding the highest bid
        coin_balance: Balance<SUI>,
        /// Whether the auction has been finalized
        auction_ended: bool,
    }

    /// Capability object granting permission to manage an auction
    public struct AuctionCap has key, store {
        id: UID,
        /// ID of the associated Auction
        `for`: ID
    }

    // ======== Events ========

    /// Emitted when a new auction is created
    public struct AuctionCreated has copy, drop {
        auction_id: ID,
        nft_id: ID,
        seller: address,
        min_bid: u64,
        end_time: u64,
    }

    /// Emitted when a bid is placed
    public struct BidPlaced has copy, drop {
        auction_id: ID,
        bidder: address,
        amount: u64,
        previous_bidder: address,
        previous_bid: u64,
    }

    /// Emitted when auction ends with a winner
    public struct AuctionEnded has copy, drop {
        auction_id: ID,
        winner: address,
        final_price: u64,
    }

    /// Emitted when winner claims NFT
    public struct NFTClaimed has copy, drop {
        auction_id: ID,
        winner: address,
        nft_id: ID,
    }

    /// Emitted when auction ends without bids
    public struct AuctionEndedNoBids has copy, drop {
        auction_id: ID,
        seller: address,
    }

    /// Emitted when auction is cancelled
    public struct AuctionCancelled has copy, drop {
        auction_id: ID,
        seller: address,
    }

    // ======== Entry Functions ========

    /// Create a new auction for an NFT
    /// Returns an AuctionCap to the seller for managing the auction
    public entry fun create_auction(
        nft: NFT, 
        min_bid: u64, 
        duration: u64, 
        clock: &Clock, 
        ctx: &mut TxContext
    ) {
        assert!(min_bid > 0, EZeroMinBid);
        assert!(duration > 0, EZeroDuration);
        
        let seller = ctx.sender();
        let end_time = clock::timestamp_ms(clock) + duration;
        let nft_id = object::id(&nft);

        let auction = Auction {
            id: object::new(ctx),
            nft: std::option::some(nft),
            seller,
            highest_bidder: seller, // Initialize to seller (indicates no bids)
            current_bid: min_bid,
            min_bid,
            end_time,
            coin_balance: balance::zero(),
            auction_ended: false,
        };

        let auction_id = object::id(&auction);

        let cap = AuctionCap {
            id: object::new(ctx),
            `for`: auction_id
        };

        event::emit(AuctionCreated {
            auction_id,
            nft_id,
            seller,
            min_bid,
            end_time,
        });

        transfer::share_object(auction);
        transfer::public_transfer(cap, seller);
    }
    
    /// Place a bid on an active auction
    /// Previous highest bidder is automatically refunded
    public entry fun place_bid(
        auction: &mut Auction, 
        clock: &Clock, 
        coin: &mut Coin<SUI>, 
        ctx: &mut TxContext
    ) {
        // Validate auction state
        assert!(!auction.auction_ended, EAuctionAlreadyEnded);
        assert!(clock::timestamp_ms(clock) < auction.end_time, EAuctionExpired);

        let bidder = ctx.sender();
        let bid_amount = coin.value();

        // Seller cannot bid on their own auction
        assert!(bidder != auction.seller, ESellerCannotBid);
        
        // Bid must be higher than current bid
        assert!(bid_amount > auction.current_bid, EBidTooLow);

        let previous_bidder = auction.highest_bidder;
        let previous_bid = auction.current_bid;

        // Refund previous highest bidder (if not the seller/initial state)
        if (previous_bidder != auction.seller) {
            let refund_balance = balance::withdraw_all(&mut auction.coin_balance);
            let refund_coin = coin::from_balance(refund_balance, ctx);
            transfer::public_transfer(refund_coin, previous_bidder);
        };

        // Update auction state
        auction.current_bid = bid_amount;
        auction.highest_bidder = bidder;

        // Transfer bid amount to auction
        let bid_coin = coin::split(coin, bid_amount, ctx);
        balance::join(&mut auction.coin_balance, coin::into_balance(bid_coin));

        event::emit(BidPlaced {
            auction_id: object::id(auction),
            bidder,
            amount: bid_amount,
            previous_bidder,
            previous_bid,
        });
    }

    /// End the auction after the end time has passed
    /// Only the auction owner (with AuctionCap) can call this
    public entry fun end_auction(
        cap: &AuctionCap, 
        auction: &mut Auction, 
        clock: &Clock, 
        ctx: &mut TxContext
    ) {
        // Verify ownership
        assert!(object::id(auction) == cap.`for`, ENotOwner);
        
        // Verify auction can be ended
        assert!(!auction.auction_ended, EAuctionAlreadyEnded);
        assert!(clock::timestamp_ms(clock) >= auction.end_time, EAuctionNotEnded);
        
        auction.auction_ended = true;

        // Check if there were any bids
        if (auction.highest_bidder == auction.seller) {
            // No bids - return NFT to seller
            let nft = std::option::extract(&mut auction.nft);
            transfer::public_transfer(nft, auction.seller);

            event::emit(AuctionEndedNoBids {
                auction_id: object::id(auction),
                seller: auction.seller,
            });
        } else {
            // Has winning bid - transfer funds to seller
            let final_price = balance::value(&auction.coin_balance);
            let payment = coin::from_balance(
                balance::withdraw_all(&mut auction.coin_balance), 
                ctx
            );
            transfer::public_transfer(payment, auction.seller);

            event::emit(AuctionEnded {
                auction_id: object::id(auction),
                winner: auction.highest_bidder,
                final_price,
            });
        }
    }

    /// Winner claims their NFT after auction ends
    public entry fun claim_nft(auction: &mut Auction, ctx: &mut TxContext) {
        // Verify auction state
        assert!(auction.auction_ended, EAuctionNotEnded);
        assert!(auction.nft.is_some(), ENFTAlreadyClaimed);
        
        let winner = ctx.sender();
        assert!(winner == auction.highest_bidder, ENotWinner);

        let nft = std::option::extract(&mut auction.nft);
        let nft_id = object::id(&nft);
        
        transfer::public_transfer(nft, winner);

        event::emit(NFTClaimed {
            auction_id: object::id(auction),
            winner,
            nft_id,
        });
    }

    /// Cancel an auction before any bids are placed
    /// Only the auction owner can cancel
    public entry fun cancel_auction(
        cap: AuctionCap, 
        auction: &mut Auction, 
        ctx: &mut TxContext
    ) {
        // Verify ownership
        assert!(object::id(auction) == cap.`for`, ENotOwner);
        
        // Can only cancel if no bids have been placed
        assert!(auction.highest_bidder == auction.seller, EAuctionHasBids);
        assert!(!auction.auction_ended, EAuctionAlreadyEnded);

        auction.auction_ended = true;

        // Return NFT to seller
        let nft = std::option::extract(&mut auction.nft);
        transfer::public_transfer(nft, auction.seller);

        event::emit(AuctionCancelled {
            auction_id: object::id(auction),
            seller: auction.seller,
        });

        // Destroy the capability
        let AuctionCap { id, `for`: _ } = cap;
        object::delete(id);
    }

    // ======== Getter Functions ========

    /// Get current highest bid amount
    public fun current_bid(auction: &Auction): u64 {
        auction.current_bid
    }

    /// Get address of highest bidder
    public fun highest_bidder(auction: &Auction): address {
        auction.highest_bidder
    }

    /// Check if auction has ended
    public fun auction_ended(auction: &Auction): bool {
        auction.auction_ended
    }

    /// Get seller address
    public fun seller(auction: &Auction): address {
        auction.seller
    }

    /// Get minimum bid amount
    public fun min_bid(auction: &Auction): u64 {
        auction.min_bid
    }

    /// Get auction end time
    public fun end_time(auction: &Auction): u64 {
        auction.end_time
    }

    /// Check if NFT is still in auction
    public fun has_nft(auction: &Auction): bool {
        auction.nft.is_some()
    }

    /// Get the auction balance
    public fun balance(auction: &Auction): u64 {
        balance::value(&auction.coin_balance)
    }

    /// Check if auction has any bids
    public fun has_bids(auction: &Auction): bool {
        auction.highest_bidder != auction.seller
    }

    /// Get the AuctionCap's associated auction ID
    public fun cap_for(cap: &AuctionCap): ID {
        cap.`for`
    }
}
