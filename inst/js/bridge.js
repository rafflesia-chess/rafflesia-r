(() => {
  const engine = globalThis.rafflesia, CP = 0.7, HOMES = { 0: "q", 4: "kq", 7: "k", 56: "Q", 60: "KQ", 63: "K" };

  const attempt = (work) => { try { return work(); } catch (e) { return { error: e.message }; } };
  const fields = (text) => text.trim().split(/\s+/).filter(Boolean);
  const square = (name) => (8 - name[1]) * 8 + "abcdefgh".indexOf(name[0]);

  /** The position after some moves, made as written whether or not the rules allow them. */
  function after(fen, moves) {
    let [rows, side, rights = "-", passant = "-", half = 0, full = 1] = fields(fen);
    const board = [...rows.replace(/\//g, "").replace(/\d/g, (n) => " ".repeat(n))];
    if (board.length !== 64 || !/^[wb]$/.test(side)) throw new Error(`cannot read the position ${fen}`);
    for (const move of fields(moves)) {
      if (!/^[a-h][1-8][a-h][1-8][qrbn]?$/.test(move)) throw new Error(`cannot read the move ${move}`);
      if (board[square(move)] === " ") throw new Error(`no piece on ${move.slice(0, 2)} for ${move}`);
      const from = square(move), to = square(move.slice(2)), piece = board[from], white = side === "w";
      const pawn = /p/i.test(piece), taken = board[to] !== " ", step = to - from;
      if (pawn && step % 8 && !taken) board[from - from % 8 + to % 8] = " ";
      if (/k/i.test(piece) && Math.abs(step) === 2) {
        const corner = step > 0 ? to + 1 : to - 2;
        board[from + step / 2] = board[corner];
        board[corner] = " ";
      }
      board[from] = " ";
      board[to] = !move[4] ? piece : white ? move[4].toUpperCase() : move[4];
      rights = [...rights].filter((r) => !`${HOMES[from]}${HOMES[to]}`.includes(r)).join("") || "-";
      const beside = [to % 8 && board[to - 1], to % 8 < 7 && board[to + 1]];
      passant = pawn && Math.abs(step) === 16 && beside.includes(white ? "p" : "P") ? move[0] + (white ? 3 : 6) : "-";
      half = pawn || taken ? 0 : +half + 1;
      full = +full + !white;
      side = white ? "b" : "w";
    }
    rows = board.join("").match(/.{8}/g).map((row) => row.replace(/ +/g, (gap) => gap.length)).join("/");
    return [rows, side, rights, passant, half, full].join(" ");
  }

  /** The engine refuses a position when the side that has just moved is in check, so the other side is asked about. */
  function inCheck(fen) {
    const [rows, side] = fields(fen);
    return "error" in Object(attempt(() => engine.evaluate(`${rows} ${side === "w" ? "b" : "w"} - -`)));
  }

  globalThis.bridge = {
    after: (fen, moves) => attempt(() => ({ fen: after(fen, moves) })),
    version: () => engine.version,
    evaluate: (fen) => attempt(() => {
      const value = engine.evaluate(fen);
      return { cp: Math.round((fields(fen)[1] === "w" ? value : -value) * CP) || 0 };
    }),
    analyse: (fen, moves, depth, ms) => attempt(() => {
      engine.clear();
      const found = engine.think(fen, { moves: fields(moves), depth, ms: ms || Infinity });
      if (found) return { ...found, line: found.line.join(" ") };
      return { ...(inCheck(after(fen, moves)) ? { mate: 0 } : { cp: 0 }), line: "", depth: 0, nodes: 0 };
    }),
  };
})();
