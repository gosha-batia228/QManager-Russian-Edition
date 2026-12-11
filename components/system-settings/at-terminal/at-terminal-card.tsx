"use client";

import {
  useState,
  useEffect,
  useRef,
  useCallback,
  useId,
  type FormEvent,
} from "react";
import {
  TerminalIcon,
  TriangleAlertIcon,
  DownloadIcon,
  CopyIcon,
  Trash2Icon,
  Gamepad2Icon,
} from "lucide-react";
import { toast } from "sonner";
import { motion } from "motion/react";
import { useTranslation } from "react-i18next";

import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import {
  Card,
  CardContent,
  CardDescription,
  CardHeader,
  CardTitle,
} from "@/components/ui/card";
import { ConditionBlock } from "@/components/system-settings/condition-block";
import { authFetch } from "@/lib/auth-fetch";
import { transitionStandard } from "@/lib/motion";
import { isMotionReduced } from "@/lib/motion-preference";
import { cn } from "@/lib/utils";
import CommandsPopover from "@/components/system-settings/at-terminal/commands-popover";
import SignalStormGame from "@/components/system-settings/at-terminal/signal-storm-game";

import { TranscriptRow } from "./transcript-row";
import {
  CGI_ENDPOINT,
  GAME_COMMAND,
  MAX_HISTORY,
  STORAGE_KEY,
  exportStamp,
  formatExport,
  generateId,
  isNearBottom,
  loadHistory,
  matchBlocked,
  matchWarning,
  saveHistory,
  type HistoryEntry,
  type PendingGate,
} from "./derive";
import {
  CARD_DESC,
  CARD_PAD,
  CARD_SHELL,
  CARD_TITLE,
  CHIP_GLYPH,
  CONSOLE_BODY,
  FOCUS_RING_ON_WARNING,
  GATE,
  HEAD_ACTION,
  HEAD_ACTIONS,
  HEAD_GLYPH,
  TRANSCRIPT,
} from "./shapes";

const K = "at_terminal";

export default function ATTerminalCard() {
  const { t } = useTranslation("system-settings");
  const [history, setHistory] = useState<HistoryEntry[]>([]);
  const [input, setInput] = useState("");
  const [isLoading, setIsLoading] = useState(false);
  const [gate, setGate] = useState<PendingGate | null>(null);
  const [gameActive, setGameActive] = useState(false);
  const [busy, setBusy] = useState(false);
  const [status, setStatus] = useState("");
  const queue = useRef({ running: false, stop: false });
  useEffect(() => () => { queue.current.stop = true; }, []);
  // Until the stored transcript has been read, neither branch is honest: the
  // empty block would flash in front of up to 100 rows about to replace it.
  const [hydrated, setHydrated] = useState(false);

  const inputId = useId();
  const historyEndRef = useRef<HTMLDivElement>(null);
  const viewportRef = useRef<HTMLDivElement>(null);
  const inputRef = useRef<HTMLTextAreaElement>(null);
  const confirmRef = useRef<HTMLButtonElement>(null);
  // Whether the reader was at the foot BEFORE the new row landed. Sampled in
  // the submit path, because by the time the effect runs the row is already in.
  const followRef = useRef(true);

  // Load history from localStorage on mount
  useEffect(() => {
    setHistory(loadHistory());
    setHydrated(true);
  }, []);

  // Opening the gate disables the prompt, and the browser blurs a disabled
  // input to <body> — so the entry half of focus has to be moved by hand.
  useEffect(() => {
    if (gate) confirmRef.current?.focus();
  }, [gate]);

  // Sync history to localStorage, and follow the foot only when the reader was
  // already there — an unconditional scroll yanks the view mid-read.
  useEffect(() => {
    if (history.length === 0) return;
    saveHistory(history);
    if (!followRef.current) return;
    historyEndRef.current?.scrollIntoView({
      behavior: isMotionReduced() ? "auto" : "smooth",
      block: "end",
    });
  }, [history]);

  const appendEntry = useCallback(
    (entry: Omit<HistoryEntry, "id" | "timestamp">) => {
      followRef.current = isNearBottom(viewportRef.current);
      setHistory((prev) => {
        const next = [
          ...prev,
          { ...entry, id: generateId(), timestamp: Date.now() },
        ];
        return next.length > MAX_HISTORY ? next.slice(-MAX_HISTORY) : next;
      });
    },
    [],
  );

  const sendCommand = useCallback(
    async (command: string) => {
      setIsLoading(true);
      try {
        const resp = await authFetch(CGI_ENDPOINT, {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({ command }),
        });
        const json = await resp.json();
        if (json.success) {
          appendEntry({
            command,
            response: json.response ?? "",
            status: "success",
          });
          return true;
        } else {
          appendEntry({
            command,
            response: json.detail ?? json.error ?? t(`${K}.responses.failed`),
            status: "error",
          });
          return false;
        }
      } catch (err) {
        appendEntry({
          command,
          response:
            err instanceof TypeError
              ? t(`${K}.responses.unreachable`)
              : t(`${K}.responses.unexpected`),
          status: "error",
        });
        return false;
      } finally {
        setIsLoading(false);
        inputRef.current?.focus();
      }
    },
    [appendEntry, t],
  );

  const handleSubmit = useCallback(async (e?: FormEvent) => {
    e?.preventDefault();
    if (queue.current.running || isLoading || gate || gameActive) return;
    const commands = input.split(/\r?\n/).map(x => x.trim()).filter(Boolean);
    if (!commands.length) return;
    if (commands.length > 100 || commands.some(x => x.length > 4096 || !/^AT/i.test(x))) {
      setStatus(t(`${K}.personal.invalid`)); return;
    }
    if (commands.length === 1) {
      const command = commands[0];
      if (command.toUpperCase() === GAME_COMMAND) {
        appendEntry({ command, response: t(`${K}.responses.game`), status: "success" });
        setInput(""); setStatus(""); setGameActive(true); return;
      }
      const blocked = matchBlocked(command);
      if (blocked) {
        appendEntry({ command, response: t(`${K}.rules.${blocked}`), status: "blocked" });
        setInput(""); setStatus(t(`${K}.personal.blocked`)); return;
      }
      const warned = matchWarning(command);
      if (warned) { setGate({ command, rule: warned }); setStatus(t(`${K}.personal.confirm`)); return; }
    }
    queue.current.running = true; queue.current.stop = false; setBusy(true);
    let pos = 0, errors = 0;
    try {
      for (; pos < commands.length; pos++) {
        const command = commands[pos];
        if (queue.current.stop) { setStatus(t(`${K}.personal.stopped`, { remaining: commands.length - pos })); return; }
        if (command.toUpperCase() === GAME_COMMAND || matchBlocked(command) || matchWarning(command)) {
          setInput(commands.slice(pos).join("\n"));
          setStatus(t(`${K}.personal.separate`, { cmd: command })); return;
        }
        setStatus(t(`${K}.personal.running`, { pos: pos + 1, total: commands.length, cmd: command }));
        if (!await sendCommand(command)) errors++;
        setInput(commands.slice(pos + 1).join("\n"));
      }
      setStatus(t(`${K}.personal.done`, { total: commands.length, ok: commands.length - errors, errors }));
    } finally { queue.current.running = false; setBusy(false); }
  }, [input, isLoading, gate, gameActive, appendEntry, sendCommand, t]);

  const handleSendAnyway = useCallback(() => {
    if (!gate) return;
    const cmd = gate.command;
    setGate(null);
    setStatus("");
    setInput("");
    sendCommand(cmd);
  }, [gate, sendCommand]);

  const handleCancelGate = useCallback(() => {
    setGate(null);
    inputRef.current?.focus();
  }, []);

  const handleClear = useCallback(() => {
    if (queue.current.running || gate || isLoading) return;
    setHistory([]);
    localStorage.removeItem(STORAGE_KEY);
    setGate(null);
    followRef.current = true;
    inputRef.current?.focus();
  }, [gate, isLoading]);

  const handleExport = useCallback(() => {
    const text = formatExport(history);
    const date = exportStamp(Date.now()).slice(0, 10);
    const blob = new Blob([text], { type: "text/plain" });
    const url = URL.createObjectURL(blob);
    const a = document.createElement("a");
    a.href = url;
    a.download = `at-terminal-export-${date}.txt`;
    // The anchor has to be in the document, and the URL has to outlive the
    // click: revoking on the same tick aborts the download in some browsers.
    document.body.append(a);
    a.click();
    a.remove();
    setTimeout(() => URL.revokeObjectURL(url), 0);
  }, [history]);

  const handleCopy = useCallback(async () => {
    const text = formatExport(history);
    try {
      try { await navigator.clipboard.writeText(text); }
      catch {
        const field = document.createElement("textarea");
        field.value = text; field.style.position = "fixed"; field.style.opacity = "0";
        document.body.append(field); field.select();
        try { if (!document.execCommand("copy")) throw new Error("copy"); }
        finally { field.remove(); }
      }
      toast.success(t(`${K}.personal.copied`));
    } catch { toast.error(t(`${K}.personal.copy_failed`)); }
  }, [history, t]);

  const isEmpty = history.length === 0;
  const inputDisabled = busy || isLoading || gate !== null || gameActive;

  return (
    <Card className={CARD_SHELL}>
      <CardHeader className={CARD_PAD}>
        <CardTitle className={CARD_TITLE}>{t(`${K}.card.title`)}</CardTitle>
        <CardDescription className={CARD_DESC}>
          {t(`${K}.card.description`)}
        </CardDescription>
        <div className={HEAD_ACTIONS}>
          {gameActive ? (
            <Badge variant="info">
              <Gamepad2Icon className={CHIP_GLYPH} />
              {t(`${K}.game.playing`)}
            </Badge>
          ) : (
            <>
              <CommandsPopover onSelect={command => { if (!inputDisabled) setInput(prev => prev.trim() ? prev.trimEnd() + "\n" + command : command); }} inputRef={inputRef} />
              <Button
                type="button"
                variant="ghost"
                onClick={handleClear}
                disabled={isEmpty || busy || isLoading || !!gate}
                className={HEAD_ACTION}
              >
                <Trash2Icon className={HEAD_GLYPH} />
                {t(`${K}.actions.clear`)}
              </Button>
              <Button type="button" variant="ghost" onClick={handleCopy} disabled={isEmpty} className={HEAD_ACTION}>
                <CopyIcon className={HEAD_GLYPH} />{t(`${K}.personal.copy`)}
              </Button>
              <Button
                type="button"
                variant="ghost"
                onClick={handleExport}
                disabled={isEmpty}
                className={HEAD_ACTION}
              >
                <DownloadIcon className={HEAD_GLYPH} />
                {t(`${K}.actions.export`)}
              </Button>
            </>
          )}
        </div>
      </CardHeader>

      {/* The game keeps the full-bleed slot it has always had — it is a direct
          Card child, not a padded content box. */}
      {gameActive ? (
        <SignalStormGame onExit={() => setGameActive(false)} />
      ) : (
        <CardContent className={cn(CARD_PAD, CONSOLE_BODY)}>
          <div
            ref={viewportRef}
            className={TRANSCRIPT.ROOT}
            role="log"
            aria-live="polite"
            aria-label={t(`${K}.transcript.label`)}
          >
            {!hydrated ? null : isEmpty ? (
              <div className={TRANSCRIPT.EMPTY}>
                <ConditionBlock
                  tone="neutral"
                  glyph={TerminalIcon}
                  ariaRole="status"
                  title={t(`${K}.empty.title`)}
                  description={t(`${K}.empty.description`)}
                  className={TRANSCRIPT.EMPTY_BLOCK}
                />
              </div>
            ) : (
              <div className={TRANSCRIPT.LIST}>
                {history.map((entry) => (
                  // Each row declares its own initial/animate: a row mounts long
                  // after the page cascade settled, and a variants-only child
                  // that mounts late renders blank.
                  <motion.div
                    key={entry.id}
                    initial={{ opacity: 0, y: 5 }}
                    animate={{ opacity: 1, y: 0 }}
                    transition={transitionStandard}
                  >
                    <TranscriptRow
                      entry={entry}
                      statusWord={t(`${K}.transcript.status.${entry.status}`)}
                      copyLabel={t(`${K}.transcript.copy`)}
                      copiedLabel={t(`${K}.transcript.copied`)}
                    />
                  </motion.div>
                ))}
                <div ref={historyEndRef} />
              </div>
            )}
          </div>

          {gate && (
            <div className={GATE.ROOT} role="alert">
              <span aria-hidden="true" className={GATE.DISC}>
                <TriangleAlertIcon className={GATE.DISC_GLYPH} />
              </span>
              <div className={GATE.BODY}>
                <span className={GATE.TITLE}>{t(`${K}.gate.title`)}</span>
                <p className={GATE.TEXT}>{t(`${K}.rules.${gate.rule}`)}</p>
                <span className={GATE.COMMAND}>{gate.command}</span>
                <div className={GATE.ACTIONS}>
                  <button
                    ref={confirmRef}
                    type="button"
                    onClick={handleSendAnyway}
                    className={cn(
                      GATE.ACTION_BASE,
                      FOCUS_RING_ON_WARNING,
                      GATE.CONFIRM,
                    )}
                  >
                    {t(`${K}.gate.confirm`)}
                  </button>
                  <button
                    type="button"
                    onClick={handleCancelGate}
                    className={cn(
                      GATE.ACTION_BASE,
                      FOCUS_RING_ON_WARNING,
                      GATE.DISMISS,
                    )}
                  >
                    {t(`${K}.gate.cancel`)}
                  </button>
                </div>
              </div>
            </div>
          )}
        </CardContent>
      )}

      {!gameActive && <CardContent className={CARD_PAD}>
        <form onSubmit={handleSubmit} className="flex flex-col gap-2 rounded-lg border p-3">
          <label htmlFor={inputId} className="text-sm font-medium">{t(`${K}.personal.title`)}</label>
          <textarea id={inputId} ref={inputRef} value={input} disabled={inputDisabled}
            onChange={e => setInput(e.target.value)}
            placeholder={'AT+QSCLK?\nAT+QCAINFO\nAT+QENG="servingcell"'}
            rows={5} spellCheck={false} autoComplete="off"
            className="w-full resize-y rounded-md border bg-transparent p-3 font-mono text-sm" />
          <div className="flex flex-wrap gap-2">
            <Button type="submit" disabled={inputDisabled || !input.trim()}>{t(`${K}.personal.run`)}</Button>
            <Button type="button" variant="ghost" disabled={!busy} onClick={() => { queue.current.stop = true; setStatus(t(`${K}.personal.stopping`)); }}>{t(`${K}.personal.stop`)}</Button>
            <Button type="button" variant="ghost" disabled={inputDisabled} onClick={() => { setInput(""); setStatus(""); }}>{t(`${K}.personal.clear`)}</Button>
          </div>
          <p role="status" className="text-xs break-all">{status}</p>
        </form>
      </CardContent>}
    </Card>
  );
}

