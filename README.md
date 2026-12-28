# ROAM

Remotely Observed Autonomous Multirotor

I've been wanting to get into embedded systems and learn more about autonomous flight, so I'm building the software for an FPV drone in Rust.

Eventually, I want to give the drone a mission and be able to see what it's doing, pause the mission, call it back, or take over the controls.

## Starting small

I'm starting with a v1 indoor, GPS-denied simulation scaled for a 75mm micro quadrotor. The drone needs to keep track of its surroundings, avoid obstacles, search for and seek a marked landing pad, hover above it, and wait for my go-ahead to land.

The v1 stack pairs Elodin with Betaflight SITL, with ROAM running offboard in Rust. Once that loop works, I'll research the sensor suite and exact 75mm hardware specs.

See [sdd-sim.pdf](sdd-sim.pdf) for the v1 design and architecture record.
