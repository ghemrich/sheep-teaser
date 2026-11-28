# Wolves and a sheep

## The story

On a magic island live a hundred wolves and one sheep. A wolf that eats the sheep
turns into a sheep itself, so the other wolves can eat it in turn. Every wolf is
perfectly logical and wants to survive. Will the sheep be eaten?

Whoever knows the puzzle knows the neat answer: start with one wolf, then two,
then three, and a pattern appears. With an odd number of wolves the sheep is
eaten, with an even number it is not. A hundred wolves, so the sheep lives.

This text asks what the puzzle would have to say before that pattern is allowed to
work. It turns out to be a lot more than the puzzle says.

## The puzzle and its published solution

**Version A**

> There are 99 wolves and 1 sheep, a wolf will turn into a sheep after eating a sheep, every wolf wants to eat a sheep but doesn't want to be eaten, every wolf is a logician. What will happen in this scenario?

**Version B**

> One hundred tigers and one sheep are put on a magic island that only has grass. Tigers can eat grass, but they would rather eat sheep. Assume:
> A. Each time only one tiger can eat one sheep, and that tiger itself will become a sheep after it eats the sheep.
> B. All tigers are smart and perfectly rational and they want to survive.
>
> Question: So will the sheep be eaten?

Version B calls the wolves tigers. Below, "wolf" means both.

Version B is from Xinfeng Zhou, *A Practical Guide to Quantitative Finance
Interviews*. The published solution is Shelvia,
[Brain Teaser 2: Tiger and Sheep](https://medium.com/@shelvia1039/brain-teaser-2-tiger-and-sheep-9293acd97012),
case by case:

- **2 tigers:** if one eats the sheep and becomes a sheep, the other eats it. So
  neither eats. The sheep is not eaten.
- **3 tigers:** if one eats and becomes a sheep, the situation resembles the 2-tiger
  case. The first tiger to realize this is safe and eats. The sheep is eaten.
- **4 tigers:** if one eats, the situation resembles the 3-tiger case, where the
  sheep gets eaten. So no tiger eats. The sheep is not eaten.
- **Pattern:** an even number of tigers, the sheep is not eaten; an odd number, it
  is eaten. With 100 tigers, the sheep is not eaten.

Two objections follow: one against the **wording** of the puzzle, one against the
**published solution**.

## 1. The model

The island has one **global state**. It is made of the **local states** of the
animals on it.

- A wolf has three local states: *wolf*, *sheep*, *eaten*. It starts as *wolf*.
  When it eats the sheep it becomes *sheep*, and then it can be eaten.
- The original sheep has two: *sheep*, *eaten*.
- Without grass, a wolf has one more: *starved*.

So when the text says "a sheep", there are two different cases: the original
sheep, or a wolf that turned into one.

```mermaid
flowchart LR
    subgraph orig["The original sheep"]
        o1["sheep"] -->|"is eaten"| o2["eaten"]
    end
    subgraph wolf["A wolf"]
        a1["wolf"] -->|"eats the sheep"| a2["sheep"]
        a2 -->|"is eaten"| a3["eaten"]
        a1 -->|"starves (no grass)"| a4["starved"]
    end
```

The only thing that happens to the global state is a **move**: a wolf eats the
sheep. The sheep becomes *eaten* and the eater becomes *sheep*. "99 wolves and 1
sheep" is only a summary of the global state, the **wolf count**. It does not say
who the sheep is.

```mermaid
flowchart LR
    A["n wolves<br/>1 sheep (the original)"] -->|"a wolf eats"| B["n-1 wolves<br/>1 sheep (a former wolf)"]
    B -->|"a wolf eats"| C["n-2 wolves<br/>1 sheep (a former wolf)"]
    C -->|"..."| D["0 wolves<br/>1 sheep"]
```

Each wolf decides with an **eat function**. Its input is a **view** of the global
state, and its output is *eat* or *wait*. What goes into the view is not given by
the text. That is what the first objection is about.

```text
Local states
  wolf:            wolf | sheep | eaten
  original sheep:  sheep | eaten

The global state is the local state of every animal.

What a wolf sees of the global state:   view(globalState) -> View
What a wolf decides:                    eat(view) -> eat | wait
```

## 2. Objection to the wording: nothing says the wolves can count

The published solution reasons with the wolf count: with n wolves, eating leaves
the eater as the sheep among n − 1 wolves, and the outcome there is already known.
The **published rule** is therefore: count the wolves; if the count is odd, eat; if
even, wait. Its view is the wolf count.

The text says the wolves are logicians (or smart, or perfectly rational) and that
they want to eat but not be eaten. It does not say that a wolf can observe how many
wolves there are. Being a good logician does not give a wolf information it was not
given. Without a count in the view, the published rule cannot be evaluated by a
wolf.

```mermaid
flowchart LR
    S["global state"] --> V1["counting view<br/>the wolf count"]
    S --> V2["last-wolf view<br/>does another wolf exist?"]
    V1 --> E1["published rule<br/>(eat if odd)"]
    V2 --> E2["last-wolf rule<br/>(eat if no other wolf)"]
    T["puzzle text"] -. "does not say<br/>which view a wolf has" .-> V1
    T -.-> V2
```

## 3. The published solution as an induction

The solution is a backward induction: it solves the small case first and builds up.

| Step | In the published solution |
|---|---|
| start | one wolf: nobody can eat it, so it eats |
| assumption | the outcome with n − 1 wolves is known |
| step | with n wolves, a wolf thinks: if I eat, I become the sheep among n − 1 wolves. If I would be eaten there, I wait; otherwise I eat |

The result: odd wolf count, the sheep is eaten; even, not. With 99 wolves it is
eaten, with 100 it is not.

```mermaid
flowchart LR
    s0["0 wolves<br/>not eaten"] --> s1["1 wolf<br/>eaten"]
    s1 --> s2["2 wolves<br/>not eaten"]
    s2 --> s3["3 wolves<br/>eaten"]
    s3 --> d["..."]
    d --> s99["99 wolves<br/>eaten"]
    s99 --> s100["100 wolves<br/>not eaten"]
```

Backward induction is a tool from game theory, defined for games of *perfect
information*. Two of its criteria matter here, and the texts give neither:

| Criterion | Meaning here | Model A (99 wolves) | Model B (100 tigers) |
|---|---|---|---|
| **Perfect information**: the mover knows exactly where in the game it is | a wolf must be able to **count the wolves**, the step uses n | ❌ nothing says what a wolf can see | ❌ same |
| **A mover at every decision point**: the game says which player moves when | there must be an **order of the wolves** | ❌ nothing says whose turn it is | ❌ "Each time only one tiger can eat one sheep" limits how many, not who or when |

```mermaid
flowchart LR
    T["puzzle text"] -->|"gives"| AM["at most one wolf eats at a time (B)"]
    T -. "does not give" .-> C["the wolf count in the view"]
    T -. "does not give" .-> S["an order of the wolves"]
    AM -.->|"is not"| S
```

## 4. Objection to the solution: "a wolf eats" hides an ordering

The tool needs a game tree where every decision point has a mover. The text gives:

```mermaid
flowchart TD
    subgraph needs["What the tool needs"]
        a0["decision point<br/>mover: w₁"] -->|"eat"| a1["decision point<br/>mover: w₂"]
        a0 -->|"wait"| a2["decision point<br/>mover: w₂"]
    end
    subgraph has["What the text gives"]
        b0["decision point<br/>mover: ?"] -->|"eat"| b1["decision point<br/>mover: ?"]
        b0 -->|"wait"| b2["decision point<br/>mover: ?"]
    end
```

The solution does use an order, without saying so:

> "The tiger that recognizes this **first** can be certain it won't be eaten and
> will proceed to eat the sheep."

Take the published rule and give it to every wolf. All wolves are in the same
situation, see the same view, and use the same eat function. So they all give the
same answer.

| wolves | each wolf sees | every wolf decides | what follows |
|---|---|---|---|
| 99 | odd count | eat | 99 wolves want to eat, only one can |
| 100 | even count | wait | nobody eats |

"Then one of them eats" skips a step. To say *this* wolf eats, something has to
distinguish it from the others:

- either one wolf **thinks differently** from the others (a different eat function),
- or there is some **coordination**: a rule, an order, a leader or a lottery that
  selects the eater among those who want to eat.

The text gives neither. "Only one wolf can eat at a time" limits what can happen
in a step, but it does not say who.

```text
Not in the texts: whose turn it is.
  nextMover(globalState) -> a wolf
```

```mermaid
flowchart TD
    same["same view<br/>same eat function"] --> dec{"decision"}
    dec -->|"eat"| all["all wolves want to eat"]
    dec -->|"wait"| none["no wolf wants to eat"]
    all --> q{"who eats?"}
    q -->|"puzzle gives no rule"| stuck["nobody can be chosen"]
    q -->|"added: order, leader, lottery"| one["one wolf eats"]
    none --> same2["nothing happens"]
```

If an order is added, it can be a fixed one (w₁ decides first, then w₂, and so on),
and the tool can solve that game. If everybody decides at once, no wolf knows what
the others choose, perfect information fails, and the tool does not apply. Either
way, the parity result is not a consequence of the puzzle. It holds for the puzzle
plus an ordering of the wolves that the puzzle does not contain.

## 5. Who is safe: only the last wolf

A wolf that has eaten is a sheep, and any wolf still around can eat it. The only
wolf that is certainly safe after eating is the last one, because there is nobody
left to eat it.

## 6. The last-wolf rule and the deadlock

### 6.1 The last-wolf rule

There are two separate things here: *how a wolf reasons* and *what a wolf can
see*.

- The reasoning is backward, like the published solution: start from the case that
  is solved by itself, the last wolf, and work from there.
- What a wolf can see is its view. The published solution goes on case after case,
  so every wolf has to know which case it is in. That needs the count.

The **last-wolf rule** uses the same backward start but stops at the first case. A wolf
that is not the last one treats every other wolf as a possible danger, so it needs
one fact only: *are there other wolves?* If there are, eating can get it eaten, so
the best choice is not to eat. Different view, same kind of reasoning.

```mermaid
flowchart TD
    a{"sheep present?"} -->|"no"| w1["WAIT"]
    a -->|"yes"| b{"other wolves exist?"}
    b -->|"no, I am the last"| e1["EAT<br/>nobody can eat me"]
    b -->|"yes"| w2["WAIT<br/>one of them could eat me"]
```

It is a different rule from the published one: for 99 wolves it waits where the
published rule eats.

It is not a way out. To know that it is the last one, a wolf still has to be able to
check whether other wolves exist, and the texts do not say that either. And the
missing order is still missing, as the next sections show.

### 6.2 The wolves are deadlocked

Each wolf's process is

```text
loop: look at the view
      if no other wolf exists: eat
      else:                    wait
```

Wolf wᵢ eats only when no other wolf is left. A wolf stops being a wolf only by
eating, and no wolf eats while others are left. Every wolf waits for the others,
and the others wait for it. That is a **deadlock**: each wolf waits for an event
that only the other wolves can cause.
All four classic conditions hold: the *wolf* state of each wolf is its own
(mutual exclusion), each wolf keeps it while it waits (hold and wait), nobody can
make another wolf eat (no preemption), and every wolf waits for every other wolf
(circular wait).

```mermaid
flowchart LR
    w1(("w₁")) -->|"waits for"| w2(("w₂"))
    w2 -->|"waits for"| w3(("w₃"))
    w3 -->|"waits for"| w1
    w1 -->|"waits for"| w3
    w3 -->|"waits for"| w2
    w2 -->|"waits for"| w1
```

```text
waitsFor(globalState, wolf) -> the wolves it waits for
  = every other wolf in the state wolf, if this wolf waits
```

The picture shows 3 wolves. With 99 or 100 the graph has the same shape: every wolf
waits for every other wolf.

The missing order from section 4 is what would break it. An order on the wolves,
with w₁ allowed to go first, would mean w₁ does not wait for the others. The
puzzle has no such order.

### 6.3 Without grass: a dead-lock

Without grass, waiting means going hungry for good. The wolves wait for each other
until they are dead. The sheep is not eaten.

*Reply:* a wolf has two desires, to eat and not to die of hunger, so it would eat
anyway. But then every wolf eats, which is the situation of section 4: all of them
want to, and nothing selects one. The coordination problem is back.

### 6.4 With grass: waiting for ever

Waiting costs nothing, so a wolf can wait to be the last one, and so can every
other wolf. Nobody moves, and nobody ever will. The sheep is never eaten.

## 7. Conclusion

The puzzle and its solution, in any version, have problems on two different
levels, at least.

- **The structure: is there a game at all?** Backward induction works on a game in
  which every decision point has a mover. The order of the wolves is that
  structure, and no version of the puzzle gives it. Without it there is nothing for
  the method to run on. It shows up as the unexplained "one of them eats", and again
  as the deadlock.
- **The method: can backward induction run on that structure?** Even with the
  structure in place, the method needs perfect information: a wolf that can see
  where in the game it is, that is, count the wolves. No version says so. The
  last-wolf rule asks for less, only a check for existence, and the texts do not
  give that either.

The two do not replace each other. One makes sure there is a correct structure at
all, the other makes the method usable on a correct structure. Fixing one leaves
the other.

```mermaid
flowchart LR
    T["puzzle text"] --> O{"order of the wolves<br/>given?"}
    O -->|"no"| X1["no game:<br/>nothing to solve"]
    O -->|"yes (added)"| C{"wolf can count<br/>(perfect information)?"}
    C -->|"no"| X2["backward induction<br/>cannot be used"]
    C -->|"yes (added)"| R["backward induction<br/>gives the parity answer"]
```

| | Claim |
|---|---|
| Wording | no information that wolves can count; "only one at a time" gives no way to choose which |
| Published solution | the induction needs both the count (perfect information) and an order of the wolves (a mover at every decision point) |
| Without grass | all wolves wait and starve, or, if they eat, the coordination problem returns |
| With grass | circular wait: deadlock, so **no wolf eats the sheep** |
