// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test, Actor} from "@goodbuild/Test.sol";
import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

interface PaymentObserver { function onFixturePayment() external; }

contract CallbackDollar is ERC20 {
    PaymentObserver private observer;
    uint256 public callbacks;

    constructor() ERC20("Test Dollar", "TEST") {}
    function mint(address to, uint256 amount) external { _mint(to, amount); }
    function observe(PaymentObserver next) external { observer = next; }

    function _update(address from, address to, uint256 amount) internal override {
        super._update(from, to, amount);
        PaymentObserver next = observer;
        if (address(next) != address(0)) {
            delete observer;
            ++callbacks;
            next.onFixturePayment();
        }
    }
}

import {HumbleBash87a7} from "../HumbleBash87a7.sol";

contract HumbleBash87a7Test is Test, PaymentObserver {
    CallbackDollar private gd;
    HumbleBash87a7 private app;
    Actor private guest;
    Actor private another;
    bool private nestedBlocked;

    function setUp() public {
        gd = new CallbackDollar();
        app = new HumbleBash87a7(gd, address(this));
        guest = newActor();
        another = newActor();
        gd.mint(address(this), 10000 ether);
        gd.mint(address(guest), 10000 ether);
        gd.approve(address(app), 10000 ether);
        app.wakeBoss("Boss", 20, 3);
    }

    function testExploitUnauthorizedCall() public {
        app.heavyHit(0, 1);
        expectRevert(guest, address(app), abi.encodeCall(app.collect, (0)), "no loot while the boss stands");
        expectRevert(guest, address(app), abi.encodeCall(app.wakeBoss, ("Two", 20, 3)), "one boss at a time");
        assertEq(app.held(), 5 ether, "the loot stays put");
    }

    function testExploitReentrancy() public {
        gd.observe(this);
        app.heavyHit(0, 1);
        assertEq(gd.callbacks(), 1, "ERC20 observer ran during payment");
        assertTrue(nestedBlocked, "the nested operation was blocked");
        assertEq(app.damageOf(0, address(this)), 10, "one heavy hit");
    }

    function onFixturePayment() external {
        require(msg.sender == address(gd));
        try app.heavyHit(0, 1) {} catch { nestedBlocked = true; }
    }

    function testOwnerIsTheWalletPassedIn() public {
        assertEq(app.publisher(), address(this), "the wallet passed in is the publisher");
    }

    
}
