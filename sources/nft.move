/// NFT Module - Creates, mints, burns, and manages NFT ownership transfers
/// This module provides core NFT functionality for the auction system
module nft_auction::nft {
    
    use std::string::String;
    use sui::event;

    // ======== Error Constants ========
    
    /// Error when trying to perform action with empty name
    const EEmptyName: u64 = 0;
    /// Error when trying to perform action with empty description
    const EEmptyDescription: u64 = 1;

    // ======== Structs ========

    /// The NFT object structure
    /// Stores metadata including name, description, and image URL
    public struct NFT has key, store {
        id: UID,
        name: String,
        description: String,
        image_url: String,
    }

    // ======== Events ========

    /// Emitted when a new NFT is minted
    public struct NFTMinted has copy, drop {
        nft_id: ID,
        name: String,
        creator: address,
    }

    /// Emitted when an NFT is transferred
    public struct NFTTransferred has copy, drop {
        nft_id: ID,
        from: address,
        to: address,
    }

    /// Emitted when an NFT is burned
    public struct NFTBurned has copy, drop {
        nft_id: ID,
        owner: address,
    }

    // ======== Public Functions ========

    /// Mint a new NFT with the given metadata
    /// The NFT is automatically transferred to the caller
    public entry fun mint(
        name: String, 
        description: String, 
        image_url: String, 
        ctx: &mut TxContext
    ) {
        // Validate inputs
        assert!(name.length() > 0, EEmptyName);
        assert!(description.length() > 0, EEmptyDescription);

        let creator = ctx.sender();
        
        let nft = NFT {
            id: object::new(ctx),
            name,
            description,
            image_url,
        };

        event::emit(NFTMinted {
            nft_id: object::id(&nft),
            name: nft.name,
            creator,
        });

        transfer::public_transfer(nft, creator);
    }

    /// Transfer an NFT to another address
    public entry fun transfer_nft(nft: NFT, recipient: address, ctx: &TxContext) {
        let from = ctx.sender();
        
        event::emit(NFTTransferred {
            nft_id: object::id(&nft),
            from,
            to: recipient,
        });

        transfer::public_transfer(nft, recipient);
    }

    /// Burn an NFT, permanently destroying it
    public entry fun burn(nft: NFT, ctx: &TxContext) {
        let owner = ctx.sender();
        
        event::emit(NFTBurned {
            nft_id: object::id(&nft),
            owner,
        });

        let NFT { id, name: _, description: _, image_url: _ } = nft;
        object::delete(id);
    }

    /// Update the NFT metadata (name, description, image_url)
    public entry fun update_metadata(
        nft: &mut NFT,
        new_name: String,
        new_description: String,
        new_image_url: String,
    ) {
        assert!(new_name.length() > 0, EEmptyName);
        assert!(new_description.length() > 0, EEmptyDescription);

        nft.name = new_name;
        nft.description = new_description;
        nft.image_url = new_image_url;
    }

    // ======== Getter Functions ========

    /// Get the NFT name
    public fun name(nft: &NFT): &String {
        &nft.name
    }

    /// Get the NFT description
    public fun description(nft: &NFT): &String {
        &nft.description
    }

    /// Get the NFT image URL
    public fun image_url(nft: &NFT): &String {
        &nft.image_url
    }

    /// Get the NFT ID
    public fun id(nft: &NFT): ID {
        object::id(nft)
    }
}
