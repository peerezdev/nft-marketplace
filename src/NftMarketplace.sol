// SPDX-License-Identifier: LGPL-3.0-only

pragma solidity 0.8.30;

import { Ownable } from "../lib/openzeppelin-contracts/contracts/access/Ownable.sol";
import { IERC721 } from "../lib/openzeppelin-contracts/contracts/token/ERC721/IERC721.sol";
import { IERC20 } from "../lib/openzeppelin-contracts/contracts/token/ERC20/IERC20.sol";
import { ReentrancyGuard } from "lib/openzeppelin-contracts/contracts/utils/ReentrancyGuard.sol";

contract NftMarketplace is Ownable, ReentrancyGuard {
    address public bidToken;
    uint8 public fee;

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

    mapping(address => mapping(uint256 => Listing)) listings;
    mapping(address => mapping(uint256 => Bidding)) biddings;

    event NewList(address indexed seller, address indexed collectionAddress, uint256 indexed tokenId, uint256 price);
    event NewBid(address indexed buyer, address indexed collectionAddress, uint256 indexed tokenId, uint256 price);
    event NewSale(address indexed buyer, address indexed collectionAddress, uint256 indexed tokenId, uint256 price);
    event NewAcceptedBid(address indexed seller, address buyer, address indexed collectionAddress, uint256 indexed tokenId, uint256 price);
    event CanceledList(address indexed seller, address indexed collectionAddress, uint256 indexed tokenId);
    event CanceledBid(address indexed buyer, address indexed collectionAddress, uint256 indexed tokenId);


    constructor(address _bidToken, uint8 _fee) Ownable(msg.sender) {
        bidToken = _bidToken;
        require(_fee <= 5, "Fee too high");
        fee = _fee;
    }

    function setFee(uint8 _fee) external onlyOwner() {
        require(_fee <= 5, "Fee too high");
        fee = _fee;
    }
    function withdrawFees() external onlyOwner() {
        (bool success, ) = owner().call{value: address(this).balance}("");
        require(success, "Withdraw failed");
    }

    function listNft(address _collectionAddress, uint256 _tokenId, uint256 _price) external nonReentrant {
        address _nftOwner = IERC721(_collectionAddress).ownerOf(_tokenId);
        require(msg.sender == _nftOwner, "Not own Nft");
        require(_price > 0, "Price must be greater than 0");
        require(IERC721(_collectionAddress).getApproved(_tokenId) == address(this) ||
            IERC721(_collectionAddress).isApprovedForAll(_nftOwner, address(this)),
            "Contract not approved");

        Listing memory _listing = Listing({
            seller: msg.sender,
            collectionAddress: _collectionAddress,
            tokenId: _tokenId,
            price: _price
        });

        listings[_collectionAddress][_tokenId] = _listing;
        emit NewList(msg.sender, _collectionAddress, _tokenId, _price);
    }

    function cancelList(address _collectionAddress, uint256 _tokenId) external nonReentrant {
        /* 
        En el video de Chema tiene el siguiente código:
        Listing memory _listing = listings[_collectionAddress][_tokenId];
        require(msg.sender == _listing.seller);

        Esto no podría tener la vulnerabilidad que si alguien vende a través de otro marketplace?
        el owner cambiaría pero el anterior propietario podría cancelar el listing
        */
        address _nftOwner = IERC721(_collectionAddress).ownerOf(_tokenId);
        require(msg.sender == _nftOwner, "Not own Nft");

        delete listings[_collectionAddress][_tokenId];

        emit CanceledList(msg.sender, _collectionAddress, _tokenId);
    }

    function bidNft(address _collectionAddress, uint256 _tokenId, uint256 _price) external nonReentrant {
        address _nftOwner = IERC721(_collectionAddress).ownerOf(_tokenId);
        require(msg.sender != _nftOwner, "You are already the owner");
        require(_price > 0, "Price must be greater than 0");
        
        Bidding memory _bid = Bidding({
            buyer: msg.sender,
            collectionAddress: _collectionAddress,
            tokenId: _tokenId,
            price: _price
        });

        biddings[_collectionAddress][_tokenId] = _bid;
        emit NewBid(msg.sender, _collectionAddress, _tokenId, _price);
    }

    function acceptBid(address _collectionAddress, uint256 _tokenId) external nonReentrant {
        Bidding memory _bid = biddings[_collectionAddress][_tokenId];
        require(_bid.buyer != address(0), "Bid not exists");

        address _nftOwner = IERC721(_collectionAddress).ownerOf(_tokenId);
        require(msg.sender == _nftOwner, "Not owner of Nft");
        require(IERC721(_collectionAddress).getApproved(_tokenId) == address(this) ||
            IERC721(_collectionAddress).isApprovedForAll(_nftOwner, address(this)),
            "Contract not approved");
        
        uint256 _feeAmount = (_bid.price * fee) / 100;
        uint256 _etherToSend = _bid.price - _feeAmount;

        delete biddings[_collectionAddress][_tokenId];
        delete listings[_collectionAddress][_tokenId];

        require(IERC20(bidToken).allowance(_bid.buyer, address(this)) >= _bid.price, "Not enough tokens allowance");
        require(IERC20(bidToken).balanceOf(_bid.buyer) >= _bid.price, "Not enough tokens");
        bool success = IERC20(bidToken).transferFrom(_bid.buyer, msg.sender, _etherToSend);
        require(success, "Transfer failed");

        IERC721(_collectionAddress).safeTransferFrom(msg.sender, _bid.buyer, _bid.tokenId);
        emit NewAcceptedBid(msg.sender, _bid.buyer, _collectionAddress, _tokenId, _bid.price);
    }
    function cancelBid(address _collectionAddress, uint256 _tokenId) external nonReentrant {
        Bidding memory _bid = biddings[_collectionAddress][_tokenId];
        require(_bid.buyer != address(0), "Bid not exists");

        require(msg.sender == _bid.buyer, "Not original bidder");
        delete biddings[_collectionAddress][_tokenId];

        emit CanceledBid(_bid.buyer, _collectionAddress, _tokenId);
    }

    function buyNft(address _collectionAddress, uint256 _tokenId) external payable nonReentrant {
        address _nftOwner = IERC721(_collectionAddress).ownerOf(_tokenId);
        require(msg.sender != _nftOwner, "You already own Nft");
        Listing memory _listing = listings[_collectionAddress][_tokenId];
        require(_listing.seller != address(0), "Listing not exists"); // This is needed because if the listing don't exists the price will be 0.
        require(msg.value == _listing.price, "The value is not the same as listing price");
        require(IERC721(_collectionAddress).getApproved(_tokenId) == address(this) ||
            IERC721(_collectionAddress).isApprovedForAll(_nftOwner, address(this)),
            "Contract not approved by seller");
        uint256 _feeAmount = (msg.value * fee) / 100;
        uint256 _etherToSend = msg.value - _feeAmount;

        delete listings[_collectionAddress][_tokenId];

        (bool success, ) = _listing.seller.call{value: _etherToSend}("");
        require(success, "Transfer failed");

        (bool success2, ) = _listing.seller.call{value: _feeAmount}("");
        require(success2, "Transfer failed");

        IERC721(_collectionAddress).safeTransferFrom(_nftOwner, msg.sender, _tokenId);

        emit NewSale(msg.sender, _collectionAddress, _tokenId, _listing.price);
    }

    function getListing(address _collectionAddress, uint256 _tokenId) external view returns (Listing memory) {
        Listing memory _list = listings[_collectionAddress][_tokenId];
        require(_list.seller != address(0), "List not exists");
        return _list;
    }

    function getBidding(address _collectionAddress, uint256 _tokenId) external view returns (Bidding memory) {
        Bidding memory _bid = biddings[_collectionAddress][_tokenId];
        require(_bid.buyer != address(0), "Bid not exists");
        return _bid;
    }

}