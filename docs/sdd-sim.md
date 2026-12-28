---
header-includes:
  - \usepackage{tikz}
  - \usepackage{booktabs}
  - \usepackage{array}
  - \usetikzlibrary{arrows.meta, positioning, fit, backgrounds, calc}
---

\begin{center}
{\LARGE\bfseries ROAM Simulation Design \& Architecture Record}\\[0.35em]
{\large v1}
\end{center}

---

# Context & Target Platform

ROAM is my project to learn embedded systems and autonomous FPV flight in Rust, starting in simulation before touching hardware. For v1, I want a realistic 75mm indoor setup with no GPS so the software is built around the limits of a tiny drone from day one.

- **75mm specs (deferred):** Exact frame geometry, mass, inertia, prop/motor pairing, and thrust/battery limits are intentionally left open to research and experimentation.
- **Payload constraint:** Too small for a Jetson-class computer or heavy depth/LiDAR payload; v1 autonomy runs **offboard** while final hardware limits are evaluated.
- **Environment:** Static, enclosed indoor room containing obstacles and a marked landing pad/target.

# Scope

- **In scope:** To-scale 75mm rigid-body simulation and static indoor room; spatial memory (2D map), obstacle avoidance, search & seek, hover, and approval-gated landing; safe hold/abort on lost target, obstacle proximity, or link loss; mock-testable Rust mission logic.
- **Out of scope:** Physical hardware, racing speeds or acrobatics, dynamic obstacles, final sensor hardware selection, onboard ML, and high-fidelity prop wash, battery sag, or motion blur.

# Architecture

ROAM mirrors the **brain-over-Betaflight** split used in autonomous FPV stacks (e.g., AI Grand Prix), adapted from racing to indoor mapping, search, and safe hovering. Betaflight remains an untouched inner loop ("reflexes"); ROAM runs offboard ("brain").

\vspace{0.6em}
\begin{center}
\begin{tikzpicture}[
  font=\sffamily\small,
  box/.style={
    rounded corners=4pt,
    line width=0.85pt,
    draw=black,
    fill=white,
    text=black,
    align=center,
    inner sep=8pt
  },
  stage/.style={
    rounded corners=3pt,
    line width=0.6pt,
    draw=black,
    fill=white,
    text=black,
    font=\sffamily\footnotesize\bfseries,
    minimum height=0.72cm,
    inner xsep=9pt,
    align=center
  },
  arr/.style={
    -{Stealth[length=5.5pt, width=4.2pt]},
    line width=0.8pt,
    draw=black
  },
  lbl/.style={
    font=\sffamily\scriptsize,
    text=black,
    fill=white,
    inner sep=2pt
  }
]
  % Top row: Elodin & Betaflight SITL
  \node[box, minimum width=5.3cm, minimum height=1.85cm] (elodin) at (0, 0) {%
    {\normalsize\bfseries Elodin}\\[3pt]
    {\scriptsize\textbf{SIMULATOR}}\\[2pt]
    {\scriptsize World, 75mm physics \& synthetic sensors}
  };

  \node[box, minimum width=5.3cm, minimum height=1.85cm] (bf) at (9.2, 0) {%
    {\normalsize\bfseries Betaflight SITL}\\[3pt]
    {\scriptsize\textbf{FLIGHT CONTROLLER (``REFLEXES'')}}\\[2pt]
    {\scriptsize PIDs, rate/angle hold \& motor mixing}
  };

  % Between Elodin and Betaflight SITL
  \draw[arr] ([yshift=0.32cm]elodin.east) -- ([yshift=0.32cm]bf.west)
    node[midway, above=2pt, lbl] {fake IMU / gyro};
  \draw[arr] ([yshift=-0.32cm]bf.west) -- ([yshift=-0.32cm]elodin.east)
    node[midway, below=2pt, lbl] {motor commands};

  % Bottom row: ROAM header + pipeline stages
  \node[font=\sffamily\footnotesize, text=black, anchor=west] (roamTitle) at (-2.4, -2.95)
    {\textbf{ROAM Companion (Rust, Offboard)} \enspace\textbar\enspace ``Brain''};

  \node[stage, minimum width=2.45cm] (s1) at (-0.05, -3.72) {State Est.};
  \node[stage, minimum width=2.25cm, right=0.65cm of s1] (s2) {2D Map};
  \node[stage, minimum width=2.45cm, right=0.65cm of s2] (s3) {Avoidance};
  \node[stage, minimum width=2.65cm, right=0.65cm of s3] (s4) {Mission FSM};

  \draw[arr] (s1) -- (s2);
  \draw[arr] (s2) -- (s3);
  \draw[arr] (s3) -- (s4);

  % Enclosing ROAM container
  \begin{pgfonlayer}{background}
    \node[
      rounded corners=5pt,
      draw=black,
      fill=white,
      line width=0.95pt,
      fit=(roamTitle)(s1)(s2)(s3)(s4)(elodin.west |- s4)(bf.east |- s4),
      inner xsep=0pt,
      inner ysep=9pt
    ] (roam) {};
  \end{pgfonlayer}

  % Vertical boundary links
  \coordinate (roamL) at (elodin.south |- roam.north);
  \coordinate (roamR) at (bf.south |- roam.north);

  \draw[arr] (elodin.south) -- (roamL)
    node[midway, lbl, align=center] {\textbf{Sensor interface}\\(deferred / open)};
  \draw[arr] (roamR) -- (bf.south)
    node[midway, lbl, align=center] {\textbf{FC-link trait}\\angle / vel / thrust};
\end{tikzpicture}
\end{center}
\vspace{0.3em}

Thin **sensor** and **FC-link** traits separate flight-controller communication from mission logic so each can be tested independently.

\vspace{0.5em}
\begin{center}
\begin{tikzpicture}[
  font=\sffamily\scriptsize,
  st/.style={
    rounded corners=8pt,
    draw=black,
    fill=white,
    line width=0.65pt,
    minimum height=0.56cm,
    inner xsep=7pt,
    text=black
  },
  arr/.style={
    -{Stealth[length=4.5pt, width=3.5pt]},
    line width=0.7pt,
    draw=black
  }
]
  \node[st] (h) {Hover};
  \node[st, right=0.42cm of h] (e) {Explore};
  \node[st, right=0.42cm of e] (d) {Detect};
  \node[st, right=0.42cm of d] (sk) {Seek};
  \node[st, line width=1.1pt, right=0.42cm of sk] (hold) {\textbf{Hold (Await Approval)}};
  \node[st, right=0.42cm of hold] (l) {Land};

  \draw[arr] (h) -- (e);
  \draw[arr] (e) -- (d);
  \draw[arr] (d) -- (sk);
  \draw[arr] (sk) -- (hold);
  \draw[arr] (hold) -- (l);

  \node[rounded corners=4pt, draw=black, dashed, line width=0.65pt,
        fill=white, minimum height=0.52cm, minimum width=9.6cm,
        below=0.55cm of $(h.west)!0.5!(hold.east)$, text=black] (safe)
        {\textbf{Safe Hold / Abort} \enspace (reachable from any active state)};

  \draw[dashed, -{Stealth[length=4pt, width=3pt]}, line width=0.6pt, draw=black]
    (h.south) -- (h.south |- safe.north);
  \draw[dashed, -{Stealth[length=4pt, width=3pt]}, line width=0.6pt, draw=black]
    (e.south) -- (e.south |- safe.north);
  \draw[dashed, -{Stealth[length=4pt, width=3pt]}, line width=0.6pt, draw=black]
    (d.south) -- (d.south |- safe.north);
  \draw[dashed, -{Stealth[length=4pt, width=3pt]}, line width=0.6pt, draw=black]
    (sk.south) -- (sk.south |- safe.north);
  \draw[dashed, -{Stealth[length=4pt, width=3pt]}, line width=0.6pt, draw=black]
    (hold.south) -- (hold.south |- safe.north);
\end{tikzpicture}
\end{center}

\vspace{0.8em}

# Architecture Decisions

\vspace{0.3em}
```{=latex}
\begingroup
\noindent
\renewcommand{\arraystretch}{1.25}%
\setlength{\tabcolsep}{7pt}%
\begin{tabular}{@{}>{\raggedright\arraybackslash}p{2.65cm} >{\raggedright\arraybackslash}p{2.9cm} >{\raggedright\arraybackslash}p{4.8cm} >{\raggedright\arraybackslash}p{4.65cm}@{}}
\toprule
\textbf{Decision} & \textbf{Choice} & \textbf{Rationale} & \textbf{Tradeoff} \\
\midrule
\addlinespace[4pt]
\textbf{Simulator} & Elodin & Modern, fast, Apache-2.0, and built with a Rust ECS for Linux and macOS. & Smaller community with fewer ready-made non-camera sensors. \\
\addlinespace[9pt]
\textbf{Flight controller} & Betaflight SITL & Matches real 75mm whoop firmware and leaves room for agile flight. & Handles stabilization only, with no built-in hold or avoidance. \\
\addlinespace[9pt]
\textbf{Compute} & Offboard (host) & A 75mm frame cannot carry a Jetson, and host execution speeds up Rust work. & Wireless latency and link loss must be handled before real flight. \\
\addlinespace[9pt]
\textbf{Flight limits} & Gentle caps in v1 & Betaflight obeys aggressive commands with no guardrails, so v1 limits tilt and speed. & Fast, dynamic flight waits until basic navigation is stable. \\
\addlinespace[9pt]
\textbf{Sensors} & Deferred (open) & Left open for research and experimentation before choosing hardware. & Sensor realism will need another pass once the suite is picked. \\
\addlinespace[9pt]
\textbf{Autonomy} & Classical first & Simple math (a 2D map, basic avoidance, and a state machine) is easy to test. & ML and RL wait until the baseline loop works reliably. \\
\addlinespace[9pt]
\textbf{Code structure} & Separate FC comms & Keeps mission logic testable without the sim and eases sim or FC swaps. & Adds a small interface layer up front. \\
\addlinespace[4pt]
\bottomrule
\end{tabular}
\endgroup
```
