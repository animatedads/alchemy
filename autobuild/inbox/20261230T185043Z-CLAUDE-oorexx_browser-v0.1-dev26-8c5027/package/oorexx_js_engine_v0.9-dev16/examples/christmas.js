// Rexxmas Christmas demo - JavaScript running on ooRexx objects.
// Idea: Gemini. Architecture/invitation: Tom Dyer. Code: Muse.

class Reindeer {
  constructor(name, speed, nose) {
    this.name = name;
    this.speed = speed;
    this.nose = nose || "brown";
  }
  describe() {
    return `${this.name} flies at ${this.speed} with a ${this.nose} nose`;
  }
  isFast() {
    return this.speed >= 40;
  }
}

class LeadReindeer extends Reindeer {
  constructor(name, speed) {
    super(name, speed, "glowing red");
  }
  describe() {
    return `${this.name} leads the team, nose ${this.nose}, speed ${this.speed}`;
  }
}

const team = [
  new LeadReindeer("Rudolph", 45),
  new Reindeer("Dasher", 42),
  new Reindeer("Dancer", 38),
  new Reindeer("Prancer", 40),
  new Reindeer("Vixen", 39),
  new Reindeer("Comet", 44),
  new Reindeer("Cupid", 37),
  new Reindeer("Donner", 41),
  new Reindeer("Blitzen", 43)
];

console.log("The team:");
for (const deer of team) {
  console.log("  " + deer.describe());
}

const fast = team.filter(d => d.isFast()).map(d => d.name);
console.log("Fast enough for Christmas Eve:", fast.join(", "));

const average = team.reduce((sum, d) => sum + d.speed, 0) / team.length;
console.log("Average speed:", average.toFixed(1));

const santa = {
  name: "Santa",
  giftsDelivered: 0,
  deliver(count) {
    this.giftsDelivered += count;
    return `${this.name} has delivered ${this.giftsDelivered} gifts`;
  }
};
console.log(santa.deliver(1000000));
console.log(santa.deliver(250000));

// A method added at runtime, on the fly.
santa.laugh = function() {
  return "Ho ho ho!";
};
console.log(santa.laugh());

// Closures counting down to Christmas.
function makeCountdown(days) {
  let remaining = days;
  return function() {
    if (remaining > 0) {
      return remaining-- + " sleeps to go";
    }
    return "Merry Christmas!";
  };
}
const countdown = makeCountdown(2);
console.log(countdown());
console.log(countdown());
console.log(countdown());

const manifest = { sleigh: "Rexxmas-1", reindeer: team.length, magic: true };
console.log("Manifest:", JSON.stringify(manifest));
console.log("Engine:", Rexxmas.engine, "version", Rexxmas.version);
