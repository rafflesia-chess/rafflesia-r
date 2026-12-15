(() => {
  const engine = globalThis.rafflesia, CP = 0.7, HOMES = { 0: "q", 4: "kq", 7: "k", 56: "Q", 60: "KQ", 63: "K" };
  const SAN = /^([KQRBN])?([a-h])?([1-8])?x?([a-h][1-8])(?:=?([QRBN]))?$/;

  const attempt = (work) => { try { return work(); } catch (e) { return { error: e.message }; } };
  const fields = (text) => text.trim().split(/\s+/).filter(Boolean);
  const square = (name) => (8 - name[1]) * 8 + "abcdefgh".indexOf(name[0]);
  const mover = (board, move) => board[square(move)].toUpperCase();

  /** The 64 squares from a8 to h1, each a piece letter or a space, and the other fields of a position. */
  function read(fen) {
    const [rows = "", side, rights = "-", passant = "-", half, full] = fields(fen);
    const board = [...rows.replace(/\//g, "").replace(/\d/g, (n) => " ".repeat(n))];
    if (board.length !== 64 || !/^[wb]$/.test(side)) throw new Error(`cannot read the position ${fen}`);
    return { board, side, rights, passant, half: +half || 0, full: +full || 1 };
  }

  /** The position after some moves, made as written whether or not the rules allow them. */
  function after(fen, moves) {
    let { board, side, rights, passant, half, full } = read(fen);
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
      half = pawn || taken ? 0 : half + 1;
      full += !white;
      side = white ? "b" : "w";
    }
    const rows = board.join("").match(/.{8}/g).map((row) => row.replace(/ +/g, (gap) => gap.length)).join("/");
    return [rows, side, rights, passant, half, full].join(" ");
  }

  /** The engine refuses a position when the side that has just moved is in check, so the other side is asked about. */
  function inCheck(fen) {
    const [rows, side] = fields(fen);
    return "error" in Object(attempt(() => engine.evaluate(`${rows} ${side === "w" ? "b" : "w"} - -`)));
  }

  /** The result of a position without legal moves: mate when the side to move is in check, a draw otherwise. */
  const ended = (fen) => ({ ...(inCheck(fen) ? { mate: 0 } : { cp: 0 }), line: "", depth: 0, nodes: 0 });

  /** The legal move, in UCI notation, that a move in UCI or standard algebraic notation stands for. */
  function understood(board, token, legal) {
    if (legal.includes(token)) return token;
    const plain = token.replace(/[+#!?]+$/, "").replace(/0/g, "O");
    const castle = { "O-O": 2, "O-O-O": -2 }[plain];
    const [, piece = "P", file, rank, target, promotion = ""] = plain.match(SAN) ?? [];
    const fits = legal.filter((m) => {
      if (castle) return mover(board, m) === "K" && square(m.slice(2)) - square(m) === castle;
      return mover(board, m) === piece && m.slice(2, 4) === target && (!file || m[0] === file) && (!rank || m[1] === rank) &&
        (m[4] ?? "") === promotion.toLowerCase();
    });
    return fits.length === 1 ? fits[0] : undefined;
  }

  /** A legal move in standard algebraic notation, given the legal moves before it and after it. */
  function written(board, move, legal, next, replies) {
    const from = square(move), to = square(move.slice(2)), piece = mover(board, move), target = move.slice(2, 4);
    let text;
    if (piece === "K" && Math.abs(to - from) === 2) text = to > from ? "O-O" : "O-O-O";
    else if (piece === "P") text = (move[0] === move[2] ? "" : `${move[0]}x`) + target + (move[4] ? `=${move[4].toUpperCase()}` : "");
    else {
      const rivals = legal.filter((m) => m !== move && m.slice(2, 4) === target && mover(board, m) === piece);
      const byFile = rivals.some((m) => m[0] === move[0]), byRank = rivals.some((m) => m[1] === move[1]);
      const which = !rivals.length ? "" : !byFile ? move[0] : !byRank ? move[1] : move.slice(0, 2);
      text = piece + which + (board[to] === " " ? "" : "x") + target;
    }
    return text + (inCheck(next) ? (replies.length ? "+" : "#") : "");
  }

  /** Plays moves in UCI or standard algebraic notation by the rules, and gives each move in both notations, the
   *  positions before the moves and after the last, and whether the last position has no legal moves. */
  function line(fen, moves) {
    let legal = engine.moves(fen);
    const fens = [after(fen, "")], uci = [], san = [];
    fields(moves).forEach((token, i) => {
      const before = fens.at(-1), { board } = read(before), move = understood(board, token, legal);
      if (!move) throw new Error(`Not a legal move: ${token}, half move ${i + 1}`);
      const next = after(before, move), replies = engine.moves(next);
      uci.push(move);
      san.push(written(board, move, legal, next, replies));
      fens.push(next);
      legal = replies;
    });
    return { uci, san, fens, finished: !legal.length };
  }

  globalThis.bridge = {
    after: (fen, moves) => attempt(() => ({ fen: after(fen, moves) })),
    line: (fen, moves) => attempt(() => line(fen, moves)),
    legal: (fen) => attempt(() => ({ moves: engine.moves(fen) })),
    version: () => engine.version,
    evaluate: (fen) => attempt(() => {
      const value = engine.evaluate(fen);
      return { cp: Math.round((fields(fen)[1] === "w" ? value : -value) * CP) || 0 };
    }),
    analyse: (fen, moves, depth, ms) => attempt(() => {
      const played = line(fen, moves);
      if (played.finished) return ended(played.fens.at(-1));
      engine.clear();
      const steps = [];
      const found = engine.think(fen, { moves: played.uci, depth, ms: ms || Infinity, tell: (step) => steps.push(step) });
      const depths = Object.fromEntries(["cp", "mate", "depth", "nodes"].map((name) => [name, steps.map((step) => step[name] ?? null)]));
      return { ...found, line: found.line.join(" "), depths: { ...depths, line: steps.map((step) => step.line.join(" ")) } };
    }),
  };
})();
