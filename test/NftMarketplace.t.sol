// SPDX-License-Identifier: LGPL-3.0-only

pragma solidity 0.8.30;

import {Test} from "forge-std/Test.sol";
import {NftMarketplace} from "../src/NftMarketplace.sol";
import {console} from "forge-std/console.sol";

import { ERC20 } from "../lib/openzeppelin-contracts/contracts/token/ERC20/ERC20.sol";
import { IERC20 } from "../lib/openzeppelin-contracts/contracts/token/ERC20/IERC20.sol";
import { ERC721 } from "../lib/openzeppelin-contracts/contracts/token/ERC721/ERC721.sol";
import { IERC721 } from "../lib/openzeppelin-contracts/contracts/token/ERC721/IERC721.sol";

contract MockNft is ERC721 {
    constructor() ERC721("MockNft", "MNft" ) {}

    function mint(address _to, uint256 _tokenId) external {
        _mint(_to, _tokenId);
    }
}

contract MockWeth is ERC20 {
    constructor() ERC20("Mock WETH", "MWETH") {}

    function mint(address _to, uint256 _amount) external {
        _mint(_to, _amount);
    }
}

contract NftMarketplaceTest is Test {
    uint8 public fee = 1;

    NftMarketplace marketplace;
    MockNft nftCollection;
    MockWeth weth;
    address deployer = vm.addr(1);
    address userA = vm.addr(2);
    address userB = vm.addr(3);
    address userC = vm.addr(4);

    function setUp() public {
        vm.startPrank(deployer);
        weth = new MockWeth();
        marketplace = new NftMarketplace(address(weth), fee);
        nftCollection = new MockNft();
        vm.stopPrank();

        vm.startPrank(userA);
        nftCollection.mint(userA, 0);
        nftCollection.mint(userB, 1);
        weth.mint(userB, 1000000);
        vm.stopPrank();
    }

    function testSetFeeTooHigh() external {
        vm.startPrank(deployer);
        vm.expectRevert("Fee too high");
        marketplace.setFee(6);
        vm.stopPrank();
    }

    function testSetFeeNotOwner() external {
        vm.startPrank(userA);
        vm.expectRevert();
        marketplace.setFee(4);
        vm.stopPrank();
    }

    function testSetFeeSuccess() external {
        vm.startPrank(deployer);
        marketplace.setFee(5);
        vm.stopPrank();
    }

    function testWithdrawFeesNotOwner() external {
        vm.startPrank(userA);
        vm.expectRevert();
        marketplace.withdrawFees();
        vm.stopPrank();
    }

    function testWithdrawFeesSuccess() external {
        uint256 _deployerBalanceBefore = deployer.balance;
        uint256 _marketplaceBalanceBefore = address(marketplace).balance;
        uint256 _amountToFund = 1 ether;

        vm.startPrank(deployer);

        assert(deployer.balance == 0);
        vm.deal(address(marketplace), _amountToFund);
        assert(_marketplaceBalanceBefore + _amountToFund == _amountToFund);

        marketplace.withdrawFees();
        vm.stopPrank();

        assert(address(marketplace).balance == 0);
        assert(_deployerBalanceBefore + _amountToFund == _amountToFund);
    }

    function testListNftNotOwned() external {
        address _collectionAddress = address(nftCollection);
        uint256 _tokenId = 1;
        uint256 _price = 1;

        vm.startPrank(userA);
        vm.expectRevert("Not own Nft");
        marketplace.listNft(_collectionAddress, _tokenId, _price);
        vm.stopPrank();
    }
    function testListNftPriceZero() external {
        address _collectionAddress = address(nftCollection);
        uint256 _tokenId = 0;
        uint256 _price = 0;

        vm.startPrank(userA);
        nftCollection.approve(address(marketplace), _tokenId);
        vm.expectRevert("Price must be greater than 0");
        marketplace.listNft(_collectionAddress, _tokenId, _price);
        vm.stopPrank();
    }
    function testListNftWithoutApprove() external {
        address _collectionAddress = address(nftCollection);
        uint256 _tokenId = 0;
        uint256 _price = 1;

        vm.startPrank(userA);
        vm.expectRevert("Contract not approved");
        marketplace.listNft(_collectionAddress, _tokenId, _price);
        vm.stopPrank();
    }

    function testListNftSuccess() external {
        address _collectionAddress = address(nftCollection);
        uint256 _tokenId = 0;
        uint256 _price = 1;

        vm.startPrank(userA);
        nftCollection.approve(address(marketplace), _tokenId);
        marketplace.listNft(_collectionAddress, _tokenId, _price);
        vm.stopPrank();

        NftMarketplace.Listing memory _list = marketplace.getListing(_collectionAddress, _tokenId);

        assert(_list.collectionAddress == _collectionAddress);
        assert(_list.tokenId == _tokenId);
        assert(_list.price == _price);
    }

    function testCancelListNotOwnNft() external {
        address _collectionAddress = address(nftCollection);
        uint256 _tokenId = 0;
        uint256 _price = 1;

        vm.startPrank(userA);
        nftCollection.approve(address(marketplace), _tokenId);
        marketplace.listNft(_collectionAddress, _tokenId, _price);
        vm.stopPrank();

        NftMarketplace.Listing memory _list = marketplace.getListing(_collectionAddress, _tokenId);

        assert(_list.collectionAddress == _collectionAddress);
        assert(_list.tokenId == _tokenId);
        assert(_list.price == _price);

        vm.startPrank(userB);
        vm.expectRevert("Not own Nft");
        marketplace.cancelList(_collectionAddress, _tokenId);
        vm.stopPrank();
    }

    function testCancelListSuccess() external {
        address _collectionAddress = address(nftCollection);
        uint256 _tokenId = 0;
        uint256 _price = 1;

        vm.startPrank(userA);
        nftCollection.approve(address(marketplace), _tokenId);
        marketplace.listNft(_collectionAddress, _tokenId, _price);

        NftMarketplace.Listing memory _list = marketplace.getListing(_collectionAddress, _tokenId);

        assert(_list.collectionAddress == _collectionAddress);
        assert(_list.tokenId == _tokenId);
        assert(_list.price == _price);

        marketplace.cancelList(_collectionAddress, _tokenId);
        
        vm.expectRevert("List not exists");
        NftMarketplace.Listing memory _listAfter = marketplace.getListing(_collectionAddress, _tokenId);
        vm.stopPrank();
    }

    function testBidNftPriceZero() external {
        address _collectionAddress = address(nftCollection);
        uint256 _tokenId = 0;
        uint256 _price = 0;

        vm.startPrank(userB);
        vm.expectRevert("Price must be greater than 0");
        marketplace.bidNft(_collectionAddress, _tokenId, _price);
        vm.stopPrank();
    }


    function testBidNftAlreadyOwn() external {
        address _collectionAddress = address(nftCollection);
        uint256 _tokenId = 0;
        uint256 _price = 1;

        vm.startPrank(userA);
        vm.expectRevert("You are already the owner");
        marketplace.bidNft(_collectionAddress, _tokenId, _price);
        vm.stopPrank();
    }

    function testBidNftNotExists() external {
        address _collectionAddress = address(nftCollection);
        uint256 _tokenId = 100000;
        uint256 _price = 1;

        vm.startPrank(userA);
        vm.expectRevert();
        marketplace.bidNft(_collectionAddress, _tokenId, _price);
        vm.stopPrank();
    }

    function testBidNftSuccess() external {
        address _collectionAddress = address(nftCollection);
        uint256 _tokenId = 0;
        uint256 _price = 1;

        vm.startPrank(userB);
        marketplace.bidNft(_collectionAddress, _tokenId, _price);
        vm.stopPrank();

        NftMarketplace.Bidding memory _bid = marketplace.getBidding(_collectionAddress, _tokenId);
        assert(_bid.collectionAddress == _collectionAddress);
        assert(_bid.tokenId == _tokenId);
        assert(_bid.price == _price);
    }
    
    function testAcceptBidNotExists() external {
        address _collectionAddress = address(nftCollection);
        uint256 _tokenId = 0;

        vm.startPrank(userA);
        vm.expectRevert("Bid not exists");
        marketplace.acceptBid(_collectionAddress, _tokenId);
        vm.stopPrank();
    }

    function testAcceptBidNotOwnNft() external {
        address _collectionAddress = address(nftCollection);
        uint256 _tokenId = 0;
        uint256 _price = 1;


        vm.startPrank(userB);
        marketplace.bidNft(_collectionAddress, _tokenId, _price);
        vm.stopPrank();

        NftMarketplace.Bidding memory _bid = marketplace.getBidding(_collectionAddress, _tokenId);
        assert(_bid.collectionAddress == _collectionAddress);
        assert(_bid.tokenId == _tokenId);
        assert(_bid.price == _price);

        vm.startPrank(userC);
        vm.expectRevert("Not owner of Nft");
        marketplace.acceptBid(_collectionAddress, _tokenId);
        vm.stopPrank();
    }

    function testAcceptBidNotApprovedNft() external {
        address _collectionAddress = address(nftCollection);
        uint256 _tokenId = 0;
        uint256 _price = 1;


        vm.startPrank(userB);
        marketplace.bidNft(_collectionAddress, _tokenId, _price);
        vm.stopPrank();

        NftMarketplace.Bidding memory _bid = marketplace.getBidding(_collectionAddress, _tokenId);
        assert(_bid.collectionAddress == _collectionAddress);
        assert(_bid.tokenId == _tokenId);
        assert(_bid.price == _price);

        vm.startPrank(userA);
        vm.expectRevert("Contract not approved");
        marketplace.acceptBid(_collectionAddress, _tokenId);
        vm.stopPrank();
    }

    function testAcceptBidNotApprovedWeth() external {
        address _collectionAddress = address(nftCollection);
        uint256 _tokenId = 0;
        uint256 _price = 1;


        vm.startPrank(userB);
        marketplace.bidNft(_collectionAddress, _tokenId, _price);
        vm.stopPrank();

        NftMarketplace.Bidding memory _bid = marketplace.getBidding(_collectionAddress, _tokenId);
        assert(_bid.collectionAddress == _collectionAddress);
        assert(_bid.tokenId == _tokenId);
        assert(_bid.price == _price);

        vm.startPrank(userA);
        IERC721(_collectionAddress).approve(address(marketplace), _tokenId);
        vm.expectRevert("Not enough tokens allowance");
        marketplace.acceptBid(_collectionAddress, _tokenId);
        vm.stopPrank();
    }

    function testAcceptBidNotEnoughTokens() external {
        address _collectionAddress = address(nftCollection);
        uint256 _tokenId = 0;
        uint256 _price = 1;


        vm.startPrank(userC);
        IERC20(address(weth)).approve(address(marketplace), 10000);
        marketplace.bidNft(_collectionAddress, _tokenId, _price);
        vm.stopPrank();

        NftMarketplace.Bidding memory _bid = marketplace.getBidding(_collectionAddress, _tokenId);
        assert(_bid.collectionAddress == _collectionAddress);
        assert(_bid.tokenId == _tokenId);
        assert(_bid.price == _price);

        vm.startPrank(userA);
        IERC721(_collectionAddress).approve(address(marketplace), _tokenId);
        vm.expectRevert("Not enough tokens");
        marketplace.acceptBid(_collectionAddress, _tokenId);
        vm.stopPrank();
    }

    function testAcceptBidSuccess() external {
        address _collectionAddress = address(nftCollection);
        uint256 _tokenId = 0;
        uint256 _price = 1;

        uint256 _userABalanceBefore = IERC20(weth).balanceOf(userA);
        uint256 _userBBalanceBefore = IERC20(weth).balanceOf(userB);

        vm.startPrank(userB);
        IERC20(address(weth)).approve(address(marketplace), 10000);
        marketplace.bidNft(_collectionAddress, _tokenId, _price);
        vm.stopPrank();

        NftMarketplace.Bidding memory _bidBefore = marketplace.getBidding(_collectionAddress, _tokenId);
        assert(_bidBefore.collectionAddress == _collectionAddress);
        assert(_bidBefore.tokenId == _tokenId);
        assert(_bidBefore.price == _price);

        vm.startPrank(userA);
        IERC721(_collectionAddress).approve(address(marketplace), _tokenId);
        marketplace.acceptBid(_collectionAddress, _tokenId);
        vm.stopPrank();

        uint256 _userABalanceAfter = IERC20(weth).balanceOf(userA);
        uint256 _userBBalanceAfter = IERC20(weth).balanceOf(userB);

        assert(_userABalanceBefore + _userABalanceAfter == _price);
        assert(_userBBalanceBefore - _userBBalanceAfter == _price);

        vm.expectRevert("Bid not exists");
        NftMarketplace.Bidding memory _bidAfter = marketplace.getBidding(_collectionAddress, _tokenId);
        
    }

    function testCancelBidNotExists() external {
        address _collectionAddress = address(nftCollection);
        uint256 _tokenId = 0;
        uint256 _price = 1;

        vm.startPrank(userB);
        vm.expectRevert("Bid not exists");
        marketplace.cancelBid(_collectionAddress, _tokenId);
        vm.stopPrank();
    }

    function testCancelBidOfAnother() external {
        address _collectionAddress = address(nftCollection);
        uint256 _tokenId = 0;
        uint256 _price = 1;

        vm.startPrank(userB);
        IERC20(weth).approve(address(marketplace), 10000);
        marketplace.bidNft(_collectionAddress, _tokenId, _price);
        vm.stopPrank();

        NftMarketplace.Bidding memory _bid = marketplace.getBidding(_collectionAddress, _tokenId);
        assert(_bid.collectionAddress == _collectionAddress);
        assert(_bid.tokenId == _tokenId);
        assert(_bid.price == _price);

        vm.startPrank(userC);
        vm.expectRevert("Not original bidder");
        marketplace.cancelBid(_collectionAddress, _tokenId);
        vm.stopPrank();
    }

    function testCancelBidSuccess() external {
        address _collectionAddress = address(nftCollection);
        uint256 _tokenId = 0;
        uint256 _price = 1;

        vm.startPrank(userB);
        IERC20(weth).approve(address(marketplace), 10000);
        marketplace.bidNft(_collectionAddress, _tokenId, _price);

        NftMarketplace.Bidding memory _bidBefore = marketplace.getBidding(_collectionAddress, _tokenId);
        assert(_bidBefore.collectionAddress == _collectionAddress);
        assert(_bidBefore.tokenId == _tokenId);
        assert(_bidBefore.price == _price);

        marketplace.cancelBid(_collectionAddress, _tokenId);
        vm.stopPrank();

        vm.expectRevert("Bid not exists");
        NftMarketplace.Bidding memory _bidAfter = marketplace.getBidding(_collectionAddress, _tokenId);
    }

    function testBuyNftNotExists() external {
        address _collectionAddress = address(nftCollection);
        uint256 _tokenId = 4;

        vm.startPrank(userA);
        vm.expectRevert();
        marketplace.buyNft(_collectionAddress, _tokenId);
        vm.stopPrank();
    }

    function testBuyNftAlreadyOwn() external {
        address _collectionAddress = address(nftCollection);
        uint256 _tokenId = 0;

        vm.startPrank(userA);
        vm.expectRevert("You already own Nft");
        marketplace.buyNft(_collectionAddress, _tokenId);
        vm.stopPrank();
    }

    function testBuyNftListNotExists() external {
        address _collectionAddress = address(nftCollection);
        uint256 _tokenId = 0;

        vm.startPrank(userB);
        vm.expectRevert("Listing not exists");
        marketplace.buyNft(_collectionAddress, _tokenId);
        vm.stopPrank();
    }

    function testBuyNftValueNotSame() external {
        address _collectionAddress = address(nftCollection);
        uint256 _tokenId = 0;
        uint256 _price = 2;

        vm.startPrank(userA);
        IERC721(_collectionAddress).approve(address(marketplace), _tokenId);
        marketplace.listNft(_collectionAddress, _tokenId, _price);
        vm.stopPrank();

        NftMarketplace.Listing memory _list = marketplace.getListing(_collectionAddress, _tokenId);

        assert(_list.collectionAddress == _collectionAddress);
        assert(_list.tokenId == _tokenId);
        assert(_list.price == _price);

        vm.startPrank(userB);
        vm.deal(userB, 10000);
        vm.expectRevert("The value is not the same as listing price");
        marketplace.buyNft{value: _price - 1}(_collectionAddress, _tokenId);
        vm.stopPrank();
    }

    function testBuyNftNotApprovedBySeller() external {
        address _collectionAddress = address(nftCollection);
        uint256 _tokenId = 0;
        uint256 _price = 2;
        uint256 _fundUserB = 10000;
        vm.deal(userB, _fundUserB);

        vm.startPrank(userA);
        IERC721(_collectionAddress).approve(address(marketplace), _tokenId);
        marketplace.listNft(_collectionAddress, _tokenId, _price);
        IERC721(_collectionAddress).approve(address(0), _tokenId);
        vm.stopPrank();

        NftMarketplace.Listing memory _list = marketplace.getListing(_collectionAddress, _tokenId);

        assert(_list.collectionAddress == _collectionAddress);
        assert(_list.tokenId == _tokenId);
        assert(_list.price == _price);

        vm.startPrank(userB);
        vm.expectRevert("Contract not approved by seller");
        marketplace.buyNft{value: _price}(_collectionAddress, _tokenId);
        vm.stopPrank();
    }

    function testBuyNftSuccess() external {
        address _collectionAddress = address(nftCollection);
        uint256 _tokenId = 0;
        uint256 _price = 2;
        uint256 _fundUserB = 10000;
        vm.deal(userB, _fundUserB);
        uint256 _userABalanceBefore = userA.balance;
        uint256 _userBBalanceBefore = userB.balance;

        address _nftOwnerBefore = IERC721(_collectionAddress).ownerOf(_tokenId);

        assert(_userABalanceBefore == 0);
        assert(_userBBalanceBefore == _fundUserB);

        vm.startPrank(userA);
        IERC721(_collectionAddress).approve(address(marketplace), _tokenId);
        marketplace.listNft(_collectionAddress, _tokenId, _price);
        vm.stopPrank();

        NftMarketplace.Listing memory _list = marketplace.getListing(_collectionAddress, _tokenId);

        assert(_list.collectionAddress == _collectionAddress);
        assert(_list.tokenId == _tokenId);
        assert(_list.price == _price);

        vm.startPrank(userB);
        marketplace.buyNft{value: _price}(_collectionAddress, _tokenId);
        vm.stopPrank();

        uint256 _userABalanceAfter = userA.balance;
        uint256 _userBBalanceAfter = userB.balance;
        address _nftOwnerAfter = IERC721(_collectionAddress).ownerOf(_tokenId);

        assert(_userABalanceBefore + _price == _userABalanceAfter);
        assert(_userBBalanceBefore - _price == _userBBalanceAfter);
        assert(_nftOwnerBefore == address(userA) && _nftOwnerAfter == address(userB));


        vm.expectRevert("List not exists");
        NftMarketplace.Listing memory _listAfter = marketplace.getListing(_collectionAddress, _tokenId);
    }

}
