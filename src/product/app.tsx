import type { Address } from "viem";
import { Hammer } from "lucide-react";
import { HumbleBash87a7Abi, HumbleBash87a7Address } from "../contracts";
import { chain, publicClient } from "../lib/chain";
import { G, T, day, gd, left, who, Pic, type Act, type Ctx, type Product, type View } from "../studio/kit";

const address = HumbleBash87a7Address[chain.id];
const load = (user: Address, at: bigint) => publicClient.readContract({ address: address!, abi: HumbleBash87a7Abi, functionName: "look", args: [user, at], authorizationList: undefined });
type Data = Awaited<ReturnType<typeof load>>;
const sample: Data = { time: T, pages: 1n, boss: { id: 6n, name: "Mr Deadline", health: 200n, damage: 131n, loot: G(850), ends: T + 98000n, teams: [74n, 57n] }, beaten: false, bosses: 7n, fallen: 5n, team: 1n, mine: 22n, rested: 0n, old: [{ id: 6n, name: "Mr Deadline", beaten: false, loot: G(850), owed: 0n }, { id: 5n, name: "The Generator", beaten: true, loot: G(1200), owed: G(96) }] };

/** Every boss has its own colour, and looks worse the harder it's been hit. */
function Monster({ id, hurt, down }: { id: number; hurt: number; down: boolean }) {
  return <div className="monster"><Pic grid={[3, 1]} at={down ? 2 : hurt > .5 ? 1 : 0} turn={id % 5 * 60} label={down ? "The boss is down" : "The boss"} /></div>;
}

function view({ d, now }: Ctx<Data>): View {
  const b = d.boss, some = d.bosses > 0n, alive = some && !d.beaten && now < Number(b.ends), part = some ? Number(b.damage) / Number(b.health) : 0, tired = now < Number(d.rested);
  const swing = (team: number, heavy: boolean, label: string): Act => ({ label, done: heavy ? "Boom. Ten damage" : "Nice hit", method: heavy ? "heavyHit" : "hit", args: () => [b.id, BigInt(team)], quick: !heavy, spend: heavy ? G(5) : undefined, say: heavy ? "Your 5 G$ goes in the loot. If the boss survives, you get it back." : undefined });
  const wake: Act = { label: "Wake a boss", done: "It’s awake. Call your team", method: "wakeBoss", fields: [{ key: "name", label: "Name the boss", kind: "text", hint: "Mr Deadline" }, { key: "health", label: "How tough", kind: "pick", start: "60", options: [["60", "Easy, 60 health"], ["200", "Hard, 200 health"], ["1000", "Whole campus, 1,000 health"]] }, { key: "days", label: "Time to beat it", kind: "pick", start: "3", options: [["1", "1 day"], ["3", "3 days"], ["7", "1 week"]] }], args: (f) => [f.text("name"), f.int("health"), f.int("days")] };
  const loot: Act = { label: "Add to the loot", done: "Loot added", method: "addLoot", fields: [{ key: "amount", label: "Amount (G$)", kind: "gd", hint: "100" }], args: (f) => [b.id, f.gd("amount")], spend: (f) => f.gd("amount") };
  return {
    scene: <div className="boss"><Monster key={String(b.damage)} id={Number(b.id)} hurt={part} down={d.beaten} /><div className="hp"><i style={{ width: some ? (1 - part) * 100 + "%" : "100%" }} /></div><b>{some ? (b.health - b.damage) + " of " + b.health + " health" : "Fast asleep"}</b><div className="teams"><span>Red <b>{String(b.teams[0])}</b></span><span>Gold <b>{String(b.teams[1])}</b></span></div></div>,
    stats: [["Loot", gd(b.loot)], ["Bosses beaten", String(d.fallen)], alive ? ["Time left", left(b.ends, now)] : ["Your damage", String(d.mine)]],
    title: !some ? "Wake the first boss" : alive ? (!d.team ? "Pick your team" : b.name) : d.beaten ? b.name + " is down" : b.name + " got away",
    text: !some ? "Name it, choose how tough it is, then call your friends." : alive ? (!d.team ? "Your first hit puts you on a team until this boss is done." : "You’ve done " + d.mine + " damage. " + (tired ? "Your next free hit is in " + left(d.rested, now) + "." : "Your free hit is ready.")) : d.beaten ? "Collect your share below, then wake the next one." : "Everyone who put G$ in can take it back below.",
    acts: !alive ? [wake] : !d.team ? [swing(1, false, "Hit for Red"), swing(2, false, "Hit for Gold")] : [!tired && swing(Number(d.team), false, "Hit it, free"), swing(Number(d.team), true, "Heavy hit, 5 G$"), loot],
    list: { title: "Boss book", empty: "No bosses yet.", cards: d.old.map((o) => ({ o, i: o.id !== b.id })).map(({ o, i }) => ({ id: String(o.id), title: o.name, value: gd(o.loot), tag: o.beaten ? "Beaten" : i || !alive ? "Got away" : "Fighting", tone: o.beaten ? "good" : i || !alive ? "warn" : undefined, acts: [o.owed > 0n && { label: "Collect " + gd(o.owed), done: "Loot collected", method: "collect", args: () => [o.id] }] })) },
  };
}

export const product: Product<Data> = { address, abi: HumbleBash87a7Abi, icon: Hammer, load, sample, view,
  layout: [["screen",["scene","stats"]],["pad",["next","extra"]],["book",["words","list","how"]]],
  how: [
  "Wake a boss and choose how tough it is.",
  "Join Red or Gold. A normal hit is free, one every hour.",
  "A heavy hit does ten times the damage. It adds 5 G$ to the loot.",
  "Beat it in time and the loot is shared: 60% to the team that hit hardest, 40% to the other, by how much each person hit.",
  "If the boss survives, everyone who put G$ in gets it back."
] };
