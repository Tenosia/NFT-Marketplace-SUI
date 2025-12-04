/// Test module for NFT Auction smart contracts
/// Contains comprehensive tests for both NFT and Auction modules
#[test_only]
module nft_auction::auction_tests {
    use sui::test_scenario::{Self as ts, Scenario};
    use sui::clock::{Self, Clock};
    use sui::coin::{Self};
    use sui::sui::SUI;
    use std::string::{Self, String};

    use nft_auction::auction::{Self, Auction, AuctionCap};
    use nft_auction::nft::{Self, NFT};

    // ======== Test Constants ========
    
    const SELLER: address = @0x1;
    const BIDDER_1: address = @0x2;
    const BIDDER_2: address = @0x3;
    const NON_PARTICIPANT: address = @0x4;

    const MIN_BID: u64 = 100;
    const DURATION_1_HOUR: u64 = 3600000; // 1 hour in ms
    
    const BID_LOW: u64 = 50;
    const BID_1: u64 = 200;
    const BID_2: u64 = 300;
    const BID_3: u64 = 500;

    // ======== Test Helper Functions ========

    /// Create a test NFT with default metadata
    fun create_test_nft(scenario: &mut Scenario): NFT {
        let ctx = ts::ctx(scenario);
        nft::mint(
            string::utf8(b"Test NFT"),
            string::utf8(b"A test NFT for auction"),
            string::utf8(b"https://example.com/test-nft.jpg"),
            ctx
        );
        ts::next_tx(scenario, SELLER);
        ts::take_from_sender<NFT>(scenario)
    }

    /// Create a test clock
    fun create_test_clock(scenario: &mut Scenario): Clock {
        clock::create_for_testing(ts::ctx(scenario))
    }

    /// Create test coin with specified amount
    fun create_test_coin(scenario: &mut Scenario, amount: u64): sui::coin::Coin<SUI> {
        coin::mint_for_testing<SUI>(amount, ts::ctx(scenario))
    }

    // ========================================
    // NFT MODULE TESTS
    // ========================================

    #[test]
    /// Test basic NFT minting functionality
    fun test_mint_nft() {
        let mut scenario = ts::begin(SELLER);
        
        // Mint an NFT
        nft::mint(
            string::utf8(b"Test NFT"), 
            string::utf8(b"A test NFT"),
            string::utf8(b"https://example.com/test-nft.jpg"),
            ts::ctx(&mut scenario)
        );
        
        // Verify NFT was created with correct metadata
        ts::next_tx(&mut scenario, SELLER);
        {
            let nft = ts::take_from_sender<NFT>(&scenario);
            assert!(nft::name(&nft) == string::utf8(b"Test NFT"), 0);
            assert!(nft::description(&nft) == string::utf8(b"A test NFT"), 1);
            assert!(nft::image_url(&nft) == string::utf8(b"https://example.com/test-nft.jpg"), 2);
            ts::return_to_sender(&scenario, nft);
        };
        
        ts::end(scenario);
    }

    #[test]
    /// Test NFT transfer between addresses
    fun test_transfer_nft() {
        let mut scenario = ts::begin(SELLER);
        
        // Mint an NFT
        nft::mint(
            string::utf8(b"Transfer Test NFT"), 
            string::utf8(b"An NFT to transfer"), 
            string::utf8(b"https://example.com/test-nft.jpg"),
            ts::ctx(&mut scenario)
        );
        
        // Transfer the NFT to another address
        ts::next_tx(&mut scenario, SELLER);
        {
            let nft = ts::take_from_sender<NFT>(&scenario);
            nft::transfer_nft(nft, BIDDER_1, ts::ctx(&scenario));
        };
        
        // Verify NFT was transferred
        ts::next_tx(&mut scenario, BIDDER_1);
        {
            let nft = ts::take_from_address<NFT>(&scenario, BIDDER_1);
            assert!(nft::name(&nft) == string::utf8(b"Transfer Test NFT"), 0);
            ts::return_to_address(BIDDER_1, nft);
        };
        
        ts::end(scenario);
    }

    #[test]
    /// Test NFT burn functionality
    fun test_burn_nft() {
        let mut scenario = ts::begin(SELLER);
        
        // Mint an NFT
        nft::mint(
            string::utf8(b"Burn Test NFT"), 
            string::utf8(b"An NFT to burn"), 
            string::utf8(b"https://example.com/burn.jpg"),
            ts::ctx(&mut scenario)
        );
        
        // Burn the NFT
        ts::next_tx(&mut scenario, SELLER);
        {
            let nft = ts::take_from_sender<NFT>(&scenario);
            nft::burn(nft, ts::ctx(&scenario));
        };
        
        // Verify NFT no longer exists
        ts::next_tx(&mut scenario, SELLER);
        {
            assert!(!ts::has_most_recent_for_sender<NFT>(&scenario), 0);
        };
        
        ts::end(scenario);
    }

    #[test]
    /// Test NFT metadata update
    fun test_update_nft_metadata() {
        let mut scenario = ts::begin(SELLER);
        
        // Mint an NFT
        nft::mint(
            string::utf8(b"Original Name"), 
            string::utf8(b"Original Description"), 
            string::utf8(b"https://example.com/original.jpg"),
            ts::ctx(&mut scenario)
        );
        
        // Update metadata
        ts::next_tx(&mut scenario, SELLER);
        {
            let mut nft = ts::take_from_sender<NFT>(&scenario);
            nft::update_metadata(
                &mut nft,
                string::utf8(b"Updated Name"),
                string::utf8(b"Updated Description"),
                string::utf8(b"https://example.com/updated.jpg")
            );
            
            assert!(nft::name(&nft) == string::utf8(b"Updated Name"), 0);
            assert!(nft::description(&nft) == string::utf8(b"Updated Description"), 1);
            ts::return_to_sender(&scenario, nft);
        };
        
        ts::end(scenario);
    }

    #[test]
    #[expected_failure(abort_code = nft::EEmptyName)]
    /// Test minting with empty name fails
    fun test_mint_empty_name_fails() {
        let mut scenario = ts::begin(SELLER);
        
        nft::mint(
            string::utf8(b""), // Empty name
            string::utf8(b"Description"),
            string::utf8(b"https://example.com/test.jpg"),
            ts::ctx(&mut scenario)
        );
        
        ts::end(scenario);
    }

    #[test]
    #[expected_failure(abort_code = nft::EEmptyDescription)]
    /// Test minting with empty description fails
    fun test_mint_empty_description_fails() {
        let mut scenario = ts::begin(SELLER);
        
        nft::mint(
            string::utf8(b"Name"),
            string::utf8(b""), // Empty description
            string::utf8(b"https://example.com/test.jpg"),
            ts::ctx(&mut scenario)
        );
        
        ts::end(scenario);
    }

    // ========================================
    // AUCTION MODULE TESTS - Creation
    // ========================================

    #[test]
    /// Test basic auction creation
    fun test_create_auction() {
        let mut scenario = ts::begin(SELLER);
        let clock = create_test_clock(&mut scenario);

        // Mint and auction NFT
        nft::mint(
            string::utf8(b"Auction NFT"), 
            string::utf8(b"NFT for auction"), 
            string::utf8(b"https://example.com/auction.jpg"),
            ts::ctx(&mut scenario)
        );

        ts::next_tx(&mut scenario, SELLER);
        {
            let nft = ts::take_from_sender<NFT>(&scenario);
            auction::create_auction(nft, MIN_BID, DURATION_1_HOUR, &clock, ts::ctx(&mut scenario));
        };

        // Verify auction was created
        ts::next_tx(&mut scenario, SELLER);
        {
            assert!(ts::has_most_recent_shared<Auction>(), 0);
            
            // Verify seller received AuctionCap
            assert!(ts::has_most_recent_for_sender<AuctionCap>(&scenario), 1);
            
            let auction = ts::take_shared<Auction>(&scenario);
            assert!(auction::seller(&auction) == SELLER, 2);
            assert!(auction::min_bid(&auction) == MIN_BID, 3);
            assert!(auction::has_nft(&auction), 4);
            assert!(!auction::has_bids(&auction), 5);
            ts::return_shared(auction);
        };

        clock::destroy_for_testing(clock);
        ts::end(scenario);
    }

    #[test]
    #[expected_failure(abort_code = auction::EZeroMinBid)]
    /// Test auction creation with zero min bid fails
    fun test_create_auction_zero_min_bid_fails() {
        let mut scenario = ts::begin(SELLER);
        let clock = create_test_clock(&mut scenario);

        nft::mint(
            string::utf8(b"Test NFT"), 
            string::utf8(b"Description"), 
            string::utf8(b"https://example.com/test.jpg"),
            ts::ctx(&mut scenario)
        );

        ts::next_tx(&mut scenario, SELLER);
        {
            let nft = ts::take_from_sender<NFT>(&scenario);
            auction::create_auction(nft, 0, DURATION_1_HOUR, &clock, ts::ctx(&mut scenario));
        };

        clock::destroy_for_testing(clock);
        ts::end(scenario);
    }

    #[test]
    #[expected_failure(abort_code = auction::EZeroDuration)]
    /// Test auction creation with zero duration fails
    fun test_create_auction_zero_duration_fails() {
        let mut scenario = ts::begin(SELLER);
        let clock = create_test_clock(&mut scenario);

        nft::mint(
            string::utf8(b"Test NFT"), 
            string::utf8(b"Description"), 
            string::utf8(b"https://example.com/test.jpg"),
            ts::ctx(&mut scenario)
        );

        ts::next_tx(&mut scenario, SELLER);
        {
            let nft = ts::take_from_sender<NFT>(&scenario);
            auction::create_auction(nft, MIN_BID, 0, &clock, ts::ctx(&mut scenario));
        };

        clock::destroy_for_testing(clock);
        ts::end(scenario);
    }

    // ========================================
    // AUCTION MODULE TESTS - Bidding
    // ========================================

    #[test]
    /// Test placing a valid bid
    fun test_place_bid() {
        let mut scenario = ts::begin(SELLER);
        let clock = create_test_clock(&mut scenario);
        
        // Create auction
        nft::mint(
            string::utf8(b"Bid Test NFT"), 
            string::utf8(b"NFT for bidding"), 
            string::utf8(b"https://example.com/bid.jpg"),
            ts::ctx(&mut scenario)
        );
        
        ts::next_tx(&mut scenario, SELLER);
        {
            let nft = ts::take_from_sender<NFT>(&scenario);
            auction::create_auction(nft, MIN_BID, DURATION_1_HOUR, &clock, ts::ctx(&mut scenario));
        };

        // Place bid
        ts::next_tx(&mut scenario, BIDDER_1);
        {
            let mut auction = ts::take_shared<Auction>(&scenario);
            let mut coin = create_test_coin(&mut scenario, BID_1);
            auction::place_bid(&mut auction, &clock, &mut coin, ts::ctx(&mut scenario));
            ts::return_shared(auction);
            coin::burn_for_testing(coin);
        };

        // Verify bid was placed
        ts::next_tx(&mut scenario, BIDDER_1);
        {
            let auction = ts::take_shared<Auction>(&scenario);
            assert!(auction::current_bid(&auction) == BID_1, 0);
            assert!(auction::highest_bidder(&auction) == BIDDER_1, 1);
            assert!(auction::has_bids(&auction), 2);
            assert!(auction::balance(&auction) == BID_1, 3);
            ts::return_shared(auction);
        };

        clock::destroy_for_testing(clock);
        ts::end(scenario);
    }

    #[test]
    /// Test multiple bids with automatic refund
    fun test_multiple_bids_with_refund() {
        let mut scenario = ts::begin(SELLER);
        let clock = create_test_clock(&mut scenario);
        
        // Create auction
        nft::mint(
            string::utf8(b"Multi Bid NFT"), 
            string::utf8(b"NFT for multiple bids"), 
            string::utf8(b"https://example.com/multi.jpg"),
            ts::ctx(&mut scenario)
        );
        
        ts::next_tx(&mut scenario, SELLER);
        {
            let nft = ts::take_from_sender<NFT>(&scenario);
            auction::create_auction(nft, MIN_BID, DURATION_1_HOUR, &clock, ts::ctx(&mut scenario));
        };

        // First bid from BIDDER_1
        ts::next_tx(&mut scenario, BIDDER_1);
        {
            let mut auction = ts::take_shared<Auction>(&scenario);
            let mut coin = create_test_coin(&mut scenario, BID_1);
            auction::place_bid(&mut auction, &clock, &mut coin, ts::ctx(&mut scenario));
            ts::return_shared(auction);
            coin::burn_for_testing(coin);
        };

        // Second bid from BIDDER_2 (outbids BIDDER_1)
        ts::next_tx(&mut scenario, BIDDER_2);
        {
            let mut auction = ts::take_shared<Auction>(&scenario);
            let mut coin = create_test_coin(&mut scenario, BID_2);
            auction::place_bid(&mut auction, &clock, &mut coin, ts::ctx(&mut scenario));
            ts::return_shared(auction);
            coin::burn_for_testing(coin);
        };

        // Verify BIDDER_2 is now highest bidder
        ts::next_tx(&mut scenario, SELLER);
        {
            let auction = ts::take_shared<Auction>(&scenario);
            assert!(auction::current_bid(&auction) == BID_2, 0);
            assert!(auction::highest_bidder(&auction) == BIDDER_2, 1);
            ts::return_shared(auction);
        };

        clock::destroy_for_testing(clock);
        ts::end(scenario);
    }

    #[test]
    #[expected_failure(abort_code = auction::EBidTooLow)]
    /// Test bid lower than current bid fails
    fun test_bid_too_low_fails() {
        let mut scenario = ts::begin(SELLER);
        let clock = create_test_clock(&mut scenario);
        
        nft::mint(
            string::utf8(b"Test NFT"), 
            string::utf8(b"Description"), 
            string::utf8(b"https://example.com/test.jpg"),
            ts::ctx(&mut scenario)
        );
        
        ts::next_tx(&mut scenario, SELLER);
        {
            let nft = ts::take_from_sender<NFT>(&scenario);
            auction::create_auction(nft, MIN_BID, DURATION_1_HOUR, &clock, ts::ctx(&mut scenario));
        };

        // Try to bid below minimum
        ts::next_tx(&mut scenario, BIDDER_1);
        {
            let mut auction = ts::take_shared<Auction>(&scenario);
            let mut coin = create_test_coin(&mut scenario, BID_LOW);
            auction::place_bid(&mut auction, &clock, &mut coin, ts::ctx(&mut scenario));
            ts::return_shared(auction);
            coin::burn_for_testing(coin);
        };

        clock::destroy_for_testing(clock);
        ts::end(scenario);
    }

    #[test]
    #[expected_failure(abort_code = auction::EAuctionExpired)]
    /// Test bidding after auction end time fails
    fun test_bid_after_expiry_fails() {
        let mut scenario = ts::begin(SELLER);
        let mut clock = create_test_clock(&mut scenario);
        
        nft::mint(
            string::utf8(b"Test NFT"), 
            string::utf8(b"Description"), 
            string::utf8(b"https://example.com/test.jpg"),
            ts::ctx(&mut scenario)
        );
        
        ts::next_tx(&mut scenario, SELLER);
        {
            let nft = ts::take_from_sender<NFT>(&scenario);
            auction::create_auction(nft, MIN_BID, DURATION_1_HOUR, &clock, ts::ctx(&mut scenario));
        };

        // Advance time past auction end
        clock::increment_for_testing(&mut clock, DURATION_1_HOUR + 1);

        // Try to bid after expiry
        ts::next_tx(&mut scenario, BIDDER_1);
        {
            let mut auction = ts::take_shared<Auction>(&scenario);
            let mut coin = create_test_coin(&mut scenario, BID_1);
            auction::place_bid(&mut auction, &clock, &mut coin, ts::ctx(&mut scenario));
            ts::return_shared(auction);
            coin::burn_for_testing(coin);
        };

        clock::destroy_for_testing(clock);
        ts::end(scenario);
    }

    #[test]
    #[expected_failure(abort_code = auction::ESellerCannotBid)]
    /// Test seller cannot bid on own auction
    fun test_seller_cannot_bid() {
        let mut scenario = ts::begin(SELLER);
        let clock = create_test_clock(&mut scenario);
        
        nft::mint(
            string::utf8(b"Test NFT"), 
            string::utf8(b"Description"), 
            string::utf8(b"https://example.com/test.jpg"),
            ts::ctx(&mut scenario)
        );
        
        ts::next_tx(&mut scenario, SELLER);
        {
            let nft = ts::take_from_sender<NFT>(&scenario);
            auction::create_auction(nft, MIN_BID, DURATION_1_HOUR, &clock, ts::ctx(&mut scenario));
        };

        // Seller tries to bid
        ts::next_tx(&mut scenario, SELLER);
        {
            let mut auction = ts::take_shared<Auction>(&scenario);
            let mut coin = create_test_coin(&mut scenario, BID_1);
            auction::place_bid(&mut auction, &clock, &mut coin, ts::ctx(&mut scenario));
            ts::return_shared(auction);
            coin::burn_for_testing(coin);
        };

        clock::destroy_for_testing(clock);
        ts::end(scenario);
    }

    // ========================================
    // AUCTION MODULE TESTS - Ending Auction
    // ========================================

    #[test]
    /// Test ending auction with winning bid
    fun test_end_auction_with_winner() {
        let mut scenario = ts::begin(SELLER);
        let mut clock = create_test_clock(&mut scenario);
        
        nft::mint(
            string::utf8(b"Winner Test NFT"), 
            string::utf8(b"NFT with winner"), 
            string::utf8(b"https://example.com/winner.jpg"),
            ts::ctx(&mut scenario)
        );
        
        ts::next_tx(&mut scenario, SELLER);
        {
            let nft = ts::take_from_sender<NFT>(&scenario);
            auction::create_auction(nft, MIN_BID, DURATION_1_HOUR, &clock, ts::ctx(&mut scenario));
        };

        // Place winning bid
        ts::next_tx(&mut scenario, BIDDER_1);
        {
            let mut auction = ts::take_shared<Auction>(&scenario);
            let mut coin = create_test_coin(&mut scenario, BID_1);
            auction::place_bid(&mut auction, &clock, &mut coin, ts::ctx(&mut scenario));
            ts::return_shared(auction);
            coin::burn_for_testing(coin);
        };

        // End auction
        clock::increment_for_testing(&mut clock, DURATION_1_HOUR + 1);
        ts::next_tx(&mut scenario, SELLER);
        {
            let mut auction = ts::take_shared<Auction>(&scenario);
            let cap = ts::take_from_sender<AuctionCap>(&scenario);
            auction::end_auction(&cap, &mut auction, &clock, ts::ctx(&mut scenario));
            ts::return_shared(auction);
            ts::return_to_sender(&scenario, cap);
        };

        // Verify auction ended
        ts::next_tx(&mut scenario, SELLER);
        {
            let auction = ts::take_shared<Auction>(&scenario);
            assert!(auction::auction_ended(&auction), 0);
            assert!(auction::highest_bidder(&auction) == BIDDER_1, 1);
            ts::return_shared(auction);
        };

        clock::destroy_for_testing(clock);
        ts::end(scenario);
    }

    #[test]
    /// Test ending auction with no bids returns NFT to seller
    fun test_end_auction_no_bids() {
        let mut scenario = ts::begin(SELLER);
        let mut clock = create_test_clock(&mut scenario);
        
        nft::mint(
            string::utf8(b"No Bids NFT"), 
            string::utf8(b"NFT without bids"), 
            string::utf8(b"https://example.com/nobids.jpg"),
            ts::ctx(&mut scenario)
        );
        
        ts::next_tx(&mut scenario, SELLER);
        {
            let nft = ts::take_from_sender<NFT>(&scenario);
            auction::create_auction(nft, MIN_BID, DURATION_1_HOUR, &clock, ts::ctx(&mut scenario));
        };

        // End auction without bids
        clock::increment_for_testing(&mut clock, DURATION_1_HOUR + 1);
        ts::next_tx(&mut scenario, SELLER);
        {
            let mut auction = ts::take_shared<Auction>(&scenario);
            let cap = ts::take_from_sender<AuctionCap>(&scenario);
            auction::end_auction(&cap, &mut auction, &clock, ts::ctx(&mut scenario));
            ts::return_shared(auction);
            ts::return_to_sender(&scenario, cap);
        };

        // Verify NFT returned to seller
        ts::next_tx(&mut scenario, SELLER);
        {
            assert!(ts::has_most_recent_for_sender<NFT>(&scenario), 0);
        };

        clock::destroy_for_testing(clock);
        ts::end(scenario);
    }

    #[test]
    #[expected_failure(abort_code = auction::EAuctionNotEnded)]
    /// Test ending auction before end time fails
    fun test_end_auction_early_fails() {
        let mut scenario = ts::begin(SELLER);
        let mut clock = create_test_clock(&mut scenario);
        
        nft::mint(
            string::utf8(b"Test NFT"), 
            string::utf8(b"Description"), 
            string::utf8(b"https://example.com/test.jpg"),
            ts::ctx(&mut scenario)
        );
        
        ts::next_tx(&mut scenario, SELLER);
        {
            let nft = ts::take_from_sender<NFT>(&scenario);
            auction::create_auction(nft, MIN_BID, DURATION_1_HOUR, &clock, ts::ctx(&mut scenario));
        };

        // Try to end auction early
        clock::increment_for_testing(&mut clock, 36000); // Only 36 seconds
        ts::next_tx(&mut scenario, SELLER);
        {
            let mut auction = ts::take_shared<Auction>(&scenario);
            let cap = ts::take_from_sender<AuctionCap>(&scenario);
            auction::end_auction(&cap, &mut auction, &clock, ts::ctx(&mut scenario));
            ts::return_shared(auction);
            ts::return_to_sender(&scenario, cap);
        };

        clock::destroy_for_testing(clock);
        ts::end(scenario);
    }

    // ========================================
    // AUCTION MODULE TESTS - Claiming NFT
    // ========================================

    #[test]
    /// Test winner claiming NFT
    fun test_claim_nft() {
        let mut scenario = ts::begin(SELLER);
        let mut clock = create_test_clock(&mut scenario);
        
        nft::mint(
            string::utf8(b"Claim Test NFT"), 
            string::utf8(b"NFT to claim"), 
            string::utf8(b"https://example.com/claim.jpg"),
            ts::ctx(&mut scenario)
        );
        
        ts::next_tx(&mut scenario, SELLER);
        {
            let nft = ts::take_from_sender<NFT>(&scenario);
            auction::create_auction(nft, MIN_BID, DURATION_1_HOUR, &clock, ts::ctx(&mut scenario));
        };

        // Place bid
        ts::next_tx(&mut scenario, BIDDER_1);
        {
            let mut auction = ts::take_shared<Auction>(&scenario);
            let mut coin = create_test_coin(&mut scenario, BID_1);
            auction::place_bid(&mut auction, &clock, &mut coin, ts::ctx(&mut scenario));
            ts::return_shared(auction);
            coin::burn_for_testing(coin);
        };

        // End auction
        clock::increment_for_testing(&mut clock, DURATION_1_HOUR + 1);
        ts::next_tx(&mut scenario, SELLER);
        {
            let mut auction = ts::take_shared<Auction>(&scenario);
            let cap = ts::take_from_sender<AuctionCap>(&scenario);
            auction::end_auction(&cap, &mut auction, &clock, ts::ctx(&mut scenario));
            ts::return_shared(auction);
            ts::return_to_sender(&scenario, cap);
        };

        // Winner claims NFT
        ts::next_tx(&mut scenario, BIDDER_1);
        {
            let mut auction = ts::take_shared<Auction>(&scenario);
            auction::claim_nft(&mut auction, ts::ctx(&mut scenario));
            ts::return_shared(auction);
        };

        // Verify winner received NFT
        ts::next_tx(&mut scenario, BIDDER_1);
        {
            assert!(ts::has_most_recent_for_sender<NFT>(&scenario), 0);
            
            let auction = ts::take_shared<Auction>(&scenario);
            assert!(!auction::has_nft(&auction), 1);
            ts::return_shared(auction);
        };

        clock::destroy_for_testing(clock);
        ts::end(scenario);
    }

    #[test]
    #[expected_failure(abort_code = auction::ENotWinner)]
    /// Test non-winner cannot claim NFT
    fun test_non_winner_claim_fails() {
        let mut scenario = ts::begin(SELLER);
        let mut clock = create_test_clock(&mut scenario);
        
        nft::mint(
            string::utf8(b"Test NFT"), 
            string::utf8(b"Description"), 
            string::utf8(b"https://example.com/test.jpg"),
            ts::ctx(&mut scenario)
        );
        
        ts::next_tx(&mut scenario, SELLER);
        {
            let nft = ts::take_from_sender<NFT>(&scenario);
            auction::create_auction(nft, MIN_BID, DURATION_1_HOUR, &clock, ts::ctx(&mut scenario));
        };

        // BIDDER_1 places winning bid
        ts::next_tx(&mut scenario, BIDDER_1);
        {
            let mut auction = ts::take_shared<Auction>(&scenario);
            let mut coin = create_test_coin(&mut scenario, BID_1);
            auction::place_bid(&mut auction, &clock, &mut coin, ts::ctx(&mut scenario));
            ts::return_shared(auction);
            coin::burn_for_testing(coin);
        };

        // End auction
        clock::increment_for_testing(&mut clock, DURATION_1_HOUR + 1);
        ts::next_tx(&mut scenario, SELLER);
        {
            let mut auction = ts::take_shared<Auction>(&scenario);
            let cap = ts::take_from_sender<AuctionCap>(&scenario);
            auction::end_auction(&cap, &mut auction, &clock, ts::ctx(&mut scenario));
            ts::return_shared(auction);
            ts::return_to_sender(&scenario, cap);
        };

        // NON_PARTICIPANT tries to claim
        ts::next_tx(&mut scenario, NON_PARTICIPANT);
        {
            let mut auction = ts::take_shared<Auction>(&scenario);
            auction::claim_nft(&mut auction, ts::ctx(&mut scenario));
            ts::return_shared(auction);
        };

        clock::destroy_for_testing(clock);
        ts::end(scenario);
    }

    #[test]
    #[expected_failure(abort_code = auction::EAuctionNotEnded)]
    /// Test claiming before auction ends fails
    fun test_claim_before_end_fails() {
        let mut scenario = ts::begin(SELLER);
        let clock = create_test_clock(&mut scenario);
        
        nft::mint(
            string::utf8(b"Test NFT"), 
            string::utf8(b"Description"), 
            string::utf8(b"https://example.com/test.jpg"),
            ts::ctx(&mut scenario)
        );
        
        ts::next_tx(&mut scenario, SELLER);
        {
            let nft = ts::take_from_sender<NFT>(&scenario);
            auction::create_auction(nft, MIN_BID, DURATION_1_HOUR, &clock, ts::ctx(&mut scenario));
        };

        // Place bid
        ts::next_tx(&mut scenario, BIDDER_1);
        {
            let mut auction = ts::take_shared<Auction>(&scenario);
            let mut coin = create_test_coin(&mut scenario, BID_1);
            auction::place_bid(&mut auction, &clock, &mut coin, ts::ctx(&mut scenario));
            ts::return_shared(auction);
            coin::burn_for_testing(coin);
        };

        // Try to claim before auction ends
        ts::next_tx(&mut scenario, BIDDER_1);
        {
            let mut auction = ts::take_shared<Auction>(&scenario);
            auction::claim_nft(&mut auction, ts::ctx(&mut scenario));
            ts::return_shared(auction);
        };

        clock::destroy_for_testing(clock);
        ts::end(scenario);
    }

    // ========================================
    // AUCTION MODULE TESTS - Cancellation
    // ========================================

    #[test]
    /// Test cancelling auction without bids
    fun test_cancel_auction() {
        let mut scenario = ts::begin(SELLER);
        let clock = create_test_clock(&mut scenario);
        
        nft::mint(
            string::utf8(b"Cancel Test NFT"), 
            string::utf8(b"NFT to cancel"), 
            string::utf8(b"https://example.com/cancel.jpg"),
            ts::ctx(&mut scenario)
        );
        
        ts::next_tx(&mut scenario, SELLER);
        {
            let nft = ts::take_from_sender<NFT>(&scenario);
            auction::create_auction(nft, MIN_BID, DURATION_1_HOUR, &clock, ts::ctx(&mut scenario));
        };

        // Cancel auction
        ts::next_tx(&mut scenario, SELLER);
        {
            let mut auction = ts::take_shared<Auction>(&scenario);
            let cap = ts::take_from_sender<AuctionCap>(&scenario);
            auction::cancel_auction(cap, &mut auction, ts::ctx(&mut scenario));
            ts::return_shared(auction);
        };

        // Verify NFT returned to seller
        ts::next_tx(&mut scenario, SELLER);
        {
            assert!(ts::has_most_recent_for_sender<NFT>(&scenario), 0);
            
            let auction = ts::take_shared<Auction>(&scenario);
            assert!(auction::auction_ended(&auction), 1);
            ts::return_shared(auction);
        };

        clock::destroy_for_testing(clock);
        ts::end(scenario);
    }

    #[test]
    #[expected_failure(abort_code = auction::EAuctionHasBids)]
    /// Test cancelling auction with bids fails
    fun test_cancel_auction_with_bids_fails() {
        let mut scenario = ts::begin(SELLER);
        let clock = create_test_clock(&mut scenario);
        
        nft::mint(
            string::utf8(b"Test NFT"), 
            string::utf8(b"Description"), 
            string::utf8(b"https://example.com/test.jpg"),
            ts::ctx(&mut scenario)
        );
        
        ts::next_tx(&mut scenario, SELLER);
        {
            let nft = ts::take_from_sender<NFT>(&scenario);
            auction::create_auction(nft, MIN_BID, DURATION_1_HOUR, &clock, ts::ctx(&mut scenario));
        };

        // Place bid
        ts::next_tx(&mut scenario, BIDDER_1);
        {
            let mut auction = ts::take_shared<Auction>(&scenario);
            let mut coin = create_test_coin(&mut scenario, BID_1);
            auction::place_bid(&mut auction, &clock, &mut coin, ts::ctx(&mut scenario));
            ts::return_shared(auction);
            coin::burn_for_testing(coin);
        };

        // Try to cancel (should fail)
        ts::next_tx(&mut scenario, SELLER);
        {
            let mut auction = ts::take_shared<Auction>(&scenario);
            let cap = ts::take_from_sender<AuctionCap>(&scenario);
            auction::cancel_auction(cap, &mut auction, ts::ctx(&mut scenario));
            ts::return_shared(auction);
        };

        clock::destroy_for_testing(clock);
        ts::end(scenario);
    }

    // ========================================
    // INTEGRATION TESTS
    // ========================================

    #[test]
    /// Full auction flow: create -> multiple bids -> end -> claim
    fun test_full_auction_flow() {
        let mut scenario = ts::begin(SELLER);
        let mut clock = create_test_clock(&mut scenario);
        
        // 1. Seller mints NFT
        nft::mint(
            string::utf8(b"Full Flow NFT"), 
            string::utf8(b"Complete auction test"), 
            string::utf8(b"https://example.com/fullflow.jpg"),
            ts::ctx(&mut scenario)
        );
        
        // 2. Seller creates auction
        ts::next_tx(&mut scenario, SELLER);
        {
            let nft = ts::take_from_sender<NFT>(&scenario);
            auction::create_auction(nft, MIN_BID, DURATION_1_HOUR, &clock, ts::ctx(&mut scenario));
        };

        // 3. First bid from BIDDER_1
        ts::next_tx(&mut scenario, BIDDER_1);
        {
            let mut auction = ts::take_shared<Auction>(&scenario);
            let mut coin = create_test_coin(&mut scenario, BID_1);
            auction::place_bid(&mut auction, &clock, &mut coin, ts::ctx(&mut scenario));
            ts::return_shared(auction);
            coin::burn_for_testing(coin);
        };

        // 4. Higher bid from BIDDER_2
        ts::next_tx(&mut scenario, BIDDER_2);
        {
            let mut auction = ts::take_shared<Auction>(&scenario);
            let mut coin = create_test_coin(&mut scenario, BID_2);
            auction::place_bid(&mut auction, &clock, &mut coin, ts::ctx(&mut scenario));
            ts::return_shared(auction);
            coin::burn_for_testing(coin);
        };

        // 5. BIDDER_1 outbids with higher amount
        ts::next_tx(&mut scenario, BIDDER_1);
        {
            let mut auction = ts::take_shared<Auction>(&scenario);
            let mut coin = create_test_coin(&mut scenario, BID_3);
            auction::place_bid(&mut auction, &clock, &mut coin, ts::ctx(&mut scenario));
            ts::return_shared(auction);
            coin::burn_for_testing(coin);
        };

        // 6. Advance time and end auction
        clock::increment_for_testing(&mut clock, DURATION_1_HOUR + 1);
        ts::next_tx(&mut scenario, SELLER);
        {
            let mut auction = ts::take_shared<Auction>(&scenario);
            let cap = ts::take_from_sender<AuctionCap>(&scenario);
            
            // Verify final state before ending
            assert!(auction::current_bid(&auction) == BID_3, 0);
            assert!(auction::highest_bidder(&auction) == BIDDER_1, 1);
            
            auction::end_auction(&cap, &mut auction, &clock, ts::ctx(&mut scenario));
            ts::return_shared(auction);
            ts::return_to_sender(&scenario, cap);
        };

        // 7. Winner (BIDDER_1) claims NFT
        ts::next_tx(&mut scenario, BIDDER_1);
        {
            let mut auction = ts::take_shared<Auction>(&scenario);
            auction::claim_nft(&mut auction, ts::ctx(&mut scenario));
            ts::return_shared(auction);
        };

        // 8. Verify final state
        ts::next_tx(&mut scenario, BIDDER_1);
        {
            // Winner has NFT
            assert!(ts::has_most_recent_for_sender<NFT>(&scenario), 0);
            
            let nft = ts::take_from_sender<NFT>(&scenario);
            assert!(nft::name(&nft) == string::utf8(b"Full Flow NFT"), 1);
            ts::return_to_sender(&scenario, nft);
            
            // Auction state
            let auction = ts::take_shared<Auction>(&scenario);
            assert!(auction::auction_ended(&auction), 2);
            assert!(!auction::has_nft(&auction), 3);
            ts::return_shared(auction);
        };

        clock::destroy_for_testing(clock);
        ts::end(scenario);
    }
}
