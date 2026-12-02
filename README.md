ElectricSpark
=============

An iPhone app, written in late 2013, that simulates electrons, protons and neutrons moving under a pairwise force built from a Taylor series. It began as a teaching tool for the textbook picture of electrostatics: opposite charges attract, like charges repel.

## Using it

| Gesture | Particle | Charge | Radius | Color |
|---|---|---|---|---|
| Tap | Electron | −1 | 1 | blue |
| Double-tap | Proton | +1 | 10 | red |
| Long-press | Neutron | 0 | 11 | green |

Each particle gets a random shade. Every particle is drawn the same size; its radius affects the physics and how colors blend when particles merge.

## The model

**Force.** The force on particle 1 from particle 2 lies along the line between them. Its component toward particle 2 is

$$F = q_1 q_2 \sum_{n=1}^{10} \frac{(-x)^n}{n}, \qquad x = \frac{\Delta t}{R_1\, r}$$

where $q$ is charge, $r$ is the distance between the particles, $R_1$ is the radius of the particle feeling the force, and $\Delta t = 0.25$. The series is the Taylor expansion of a logarithm, so

$$F \approx -q_1 q_2 \ln\!\left(1 + \frac{\Delta t}{R_1 r}\right).$$

- Opposite charges attract ($F > 0$, toward each other) and like charges repel ($F < 0$).
- Far apart, $F \approx -q_1 q_2\,\Delta t/(R_1 r)$: a $1/r$ force whose effect is divided by the particle's radius, which plays the role of mass.
- Close together, the logarithm grows more slowly than $1/r$.
- The series converges for $x < 1$. Particles merge before $x$ reaches about 0.79, and the ten terms used stay within 0.7% of the logarithm.
- Neutral particles (charge 0) neither feel nor exert this force.

**Motion.** Each step, every particle's force is computed from the same positions, then added directly to its position. There is no velocity: this is a first-order model, not Newton's second law. The simulation steps about 40 times per second.

**Merging.** Two particles closer than $\sqrt{0.1} \approx 0.32$ points merge into one, and any chain of overlapping particles merges as a single group. Charges and radii add; the new particle sits at the radius-weighted center, keeps the radius-weighted force from that step, and blends the colors. An electron and a proton attract and merge into a neutral particle of radius 11: the same charge and radius as a neutron.

## Building

Open `ElectricSpark.xcodeproj` in Xcode and run on an iOS 17+ simulator or device. The tests (`ElectricSparkTests`, ⌘U) check the force law against the closed-form logarithm, the attract/repel signs, merging, and reference trajectories computed independently.

## History

The commit history from November–December 2013 records the model taking shape: a Coulomb-style force (Dec 9), the switch to a Taylor series of the trajectory (Dec 10), "Changed n factorial to n" (Dec 12), and radius as mass (Dec 18, 12:17). The 12:17 version computes the force described above.

Three later edits that afternoon introduced bugs. The last of them is preserved under the tag [`v2013-original`](https://github.com/batchprocess128/ElectricSpark/tree/v2013-original).

1. **Distance overwritten (13:25).** `[r normalize]` rescales `r` in place, and it moved inside the series loop, so every term after the first would have used a distance of 1. (The Dec 9 force had the same problem: it normalized `r` before dividing by its squared length.)
2. **Reversed sign (14:01, "Edited taylor series term").** The term became $(q_1 q_2/n)(-1/R_1)^{n+1}(\Delta t/r)^n$. Compared with 12:17 that multiplies each term by $-1/R_1$, so like charges attracted and opposite charges repelled. (A 13:42 edit had already added one extra factor of $1/R_1$ with the correct sign.)
3. **Integer division (14:01).** `charge` is an `int`, so `q1*q2/n` is integer division: with the ±1 charges of single particles, every term after the first was zero. This hid bug 1. The same edit also dropped the series from ten terms to nine.

Merging also crashed the app, because particles were added to and removed from the list while it was being iterated. (The crash was observed on current iOS; the 2013 behavior is inferred.)

In 2026 all of these were fixed, restoring the 12:17 form of the series (ten terms), and the project was updated to build and run on current iOS (scene lifecycle, deployment target). Fixing everything did not just change the numbers; it reversed which particles attract.
