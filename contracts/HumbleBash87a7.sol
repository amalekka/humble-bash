// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

import {GoodBuildContext} from "./goodbuild/GoodBuildContext.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

error AlreadySetUp();
error NotForThisWallet();
error CheckTheDetails();
error NotOpenRightNow();
error AlreadyDone();
error NothingToCollect();

abstract contract StudioApp is ReentrancyGuard, GoodBuildContext {
    using SafeERC20 for IERC20;

    IERC20 public immutable gd;
    /// The person this app belongs to: their own wallet, passed in, because GoodBuild's daily contract deploys it.
    address public publisher;
    /// G$ this app holds for people. Never more than its balance.
    uint256 public held;

    event MoneyIn(address indexed from, uint256 amount);
    event MoneyOut(address indexed to, uint256 amount);

    constructor(IERC20 gd_, address publisher_) {
        gd = gd_;
        if (publisher_ != address(0)) _start(publisher_);
    }

    /// Runs only while a pointer to the master is being created: a contract has no code until its creation ends.
    function setUp(address publisher_) external {
        if (address(this).code.length != 0 || publisher_ == address(0)) revert AlreadySetUp();
        _start(publisher_);
    }

    function _start(address publisher_) private {
        publisher = publisher_;
        _begin();
    }

    function _begin() internal virtual {}

    modifier onlyPublisher() {
        if (_msgSender() != publisher) revert NotForThisWallet();
        _;
    }

    function _take(uint256 amount) internal {
        if (amount == 0) revert CheckTheDetails();
        held += amount;
        emit MoneyIn(_msgSender(), amount);
        gd.safeTransferFrom(_msgSender(), address(this), amount);
    }

    function _give(address to, uint256 amount) internal {
        if (amount == 0) return;
        held -= amount;
        emit MoneyOut(to, amount);
        gd.safeTransfer(to, amount);
    }

    function _words(string calldata text) internal pure {
        if (bytes(text).length == 0 || bytes(text).length > 96) revert CheckTheDetails();
    }

    /// Longer writing: a page, a pitch, a message.
    function _long(string calldata text) internal pure {
        if (bytes(text).length == 0 || bytes(text).length > 280) revert CheckTheDetails();
    }

    /// Which records a page holds, newest first: the place after its newest one, and how many it has.
    function _page(uint256 count, uint256 back, uint256 size) internal pure returns (uint256 top, uint256 shown) {
        top = back > count / size ? 0 : count - back * size;
        shown = _min(top, size);
    }

    function _pages(uint256 count, uint256 size) internal pure returns (uint256) { return count == 0 ? 1 : (count + size - 1) / size; }

    function _min(uint256 a, uint256 b) internal pure returns (uint256) {
        return a < b ? a : b;
    }
}

contract HumbleBash87a7 is StudioApp {
    constructor(IERC20 gd_, address publisher_) StudioApp(gd_, publisher_) {}

    error CatchYourBreath();
    error StayOnYourTeam();

    struct Boss { uint256 id; string name; uint256 health; uint256 damage; uint256 loot; uint256 ends; uint256[2] teams; }
    struct Look { uint256 time; uint256 pages; Boss boss; bool beaten; uint256 bosses; uint256 fallen; uint256 team; uint256 mine; uint256 rested; Old[] old; }
    struct Old { uint256 id; string name; bool beaten; uint256 loot; uint256 owed; }

    uint256 public constant HEAVY = 5 ether;
    uint256 public fallen;
    Boss[] private bosses;
    mapping(uint256 => mapping(address => uint256)) public teamOf;
    mapping(uint256 => mapping(address => uint256)) public damageOf;
    mapping(uint256 => mapping(address => uint256)) public paidIn;
    mapping(uint256 => mapping(address => bool)) public collected;
    mapping(address => uint256) public rested;

    function wakeBoss(string calldata name, uint256 health, uint256 days_) external {
        _words(name);
        if (bosses.length != 0 && _alive(bosses[bosses.length - 1])) revert NotOpenRightNow();
        if (health < 20 || health > 100000 || days_ == 0 || days_ > 30) revert CheckTheDetails();
        Boss storage boss = bosses.push();
        (boss.id, boss.name, boss.health, boss.ends) = (bosses.length - 1, name, health, block.timestamp + days_ * 1 days);
    }

    function _alive(Boss storage boss) private view returns (bool) { return boss.damage < boss.health && block.timestamp < boss.ends; }

    function _hit(uint256 id, uint256 team, uint256 power) private {
        if (id >= bosses.length || !_alive(bosses[id])) revert NotOpenRightNow();
        if (team != 1 && team != 2) revert CheckTheDetails();
        address me = _msgSender();
        if (teamOf[id][me] == 0) teamOf[id][me] = team;
        else if (teamOf[id][me] != team) revert StayOnYourTeam();
        Boss storage boss = bosses[id];
        power = _min(power, boss.health - boss.damage);
        boss.damage += power;
        boss.teams[team - 1] += power;
        damageOf[id][me] += power;
        if (boss.damage == boss.health) ++fallen;
    }

    function hit(uint256 id, uint256 team) external {
        if (block.timestamp < rested[_msgSender()]) revert CatchYourBreath();
        rested[_msgSender()] = block.timestamp + 1 hours;
        _hit(id, team, 1);
    }

    function heavyHit(uint256 id, uint256 team) external nonReentrant {
        _hit(id, team, 10);
        _addLoot(id, HEAVY);
    }

    function addLoot(uint256 id, uint256 amount) external nonReentrant {
        if (id >= bosses.length || !_alive(bosses[id])) revert NotOpenRightNow();
        _addLoot(id, amount);
    }

    function _addLoot(uint256 id, uint256 amount) private {
        bosses[id].loot += amount;
        paidIn[id][_msgSender()] += amount;
        _take(amount);
    }

    function owedTo(uint256 id, address who) public view returns (uint256) {
        if (id >= bosses.length || collected[id][who] || _alive(bosses[id])) return 0;
        Boss storage boss = bosses[id];
        if (boss.damage < boss.health) return paidIn[id][who];
        uint256 team = teamOf[id][who];
        if (team == 0) return 0;
        uint256 mine = boss.teams[team - 1];
        uint256 other = boss.teams[2 - team];
        uint256 share = other == 0 ? 100 : mine > other || (mine == other && team == 1) ? 60 : 40;
        return boss.loot * share * damageOf[id][who] / (100 * mine);
    }

    function collect(uint256 id) external nonReentrant {
        uint256 out = owedTo(id, _msgSender());
        if (out == 0) revert NothingToCollect();
        collected[id][_msgSender()] = true;
        _give(_msgSender(), out);
    }

    function look(address user, uint256 back) external view returns (Look memory v) {
        v.time = block.timestamp;
        v.bosses = bosses.length;
        v.fallen = fallen;
        v.rested = rested[user];
        (uint256 top, uint256 size) = _page(bosses.length, back, 8);
        v.pages = _pages(bosses.length, 8);
        v.old = new Old[](size);
        if (bosses.length == 0) return v;
        uint256 last = bosses.length - 1;
        v.boss = bosses[last];
        v.beaten = v.boss.damage == v.boss.health;
        v.team = teamOf[last][user];
        v.mine = damageOf[last][user];
        for (uint256 i; i < size; ++i) {
            Boss storage boss = bosses[top - 1 - i];
            v.old[i] = Old(boss.id, boss.name, boss.damage == boss.health, boss.loot, owedTo(boss.id, user));
        }
    }
}
