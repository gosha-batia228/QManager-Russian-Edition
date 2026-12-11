"use client";
import { useEffect, useRef, useState } from "react";
import { useTranslation } from "react-i18next";
import { authFetch } from "@/lib/auth-fetch";
import { Button } from "@/components/ui/button";

type Measurement = {
  ok: boolean; running?: boolean; phase?: string; error?: string | null;
  download_mbps?: number | null; upload_mbps?: number | null;
  ping_ms?: number | null; jitter_ms?: number | null; current_mbps?: number | null;
  server?: string | null; quality?: string;
};
const endpoint = "/cgi-bin/quecmanager/at_cmd/yandex_speedtest.sh";

export function YandexSpeedtestPanel({ open }: { open: boolean }) {
  const { t } = useTranslation("dashboard");
  const [state, setState] = useState<Measurement | null>(null);
  const [busy, setBusy] = useState(false);
  const [failed, setFailed] = useState(false);
  const generation = useRef(0);
  const actionBusy = useRef(false);
  useEffect(() => {
    if (!open) return;
    let cancelled = false;
    let timer: ReturnType<typeof setTimeout>;
    const poll = async () => {
      const current = generation.current;
      if (!document.hidden && !actionBusy.current) {
        try {
          const res = await authFetch(endpoint, { cache: "no-store" });
          if (!res.ok) throw new Error("HTTP");
          const data: Measurement = await res.json();
          if (!cancelled && current === generation.current) { setState(data); setFailed(false); }
        } catch { if (!cancelled && current === generation.current) setFailed(true); }
      }
      if (!cancelled) timer = setTimeout(poll, 1200);
    };
    void poll();
    return () => { cancelled = true; clearTimeout(timer); };
  }, [open]);
  async function act(action: "start" | "stop") {
    if (actionBusy.current) return;
    actionBusy.current = true; generation.current++;
    setBusy(true); setFailed(false);
    try {
      const res = await authFetch(endpoint, { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ action }) });
      if (!res.ok) throw new Error("HTTP");
      setState(await res.json());
    } catch { setFailed(true); }
    finally { actionBusy.current = false; generation.current++; setBusy(false); }
  }
  const metrics = [
    ["speedtest.result_download", state?.download_mbps, "speedtest.unit_mbps"],
    ["speedtest.result_upload", state?.upload_mbps, "speedtest.unit_mbps"],
    ["speedtest.result_ping", state?.ping_ms, "speedtest.unit_ms"],
    ["yandex_speedtest.jitter", state?.jitter_ms, "speedtest.unit_ms"],
  ] as const;
  const phase = state?.phase ?? "";
  const phaseKey = ["prepare", "download", "upload", "latency", "complete", "error"].includes(phase) ? phase : "idle";
  return <div className="flex flex-col gap-3">
    <p className="text-sm text-on-surface-variant">{t("yandex_speedtest.description")}</p>
    <div role="status" className="text-sm font-medium">{t("yandex_speedtest.phase_" + phaseKey)}</div>
    <div className="grid grid-cols-2 gap-2">
      {metrics.map(([label, value, unit]) => <div key={label} className="rounded-tile bg-surface-container p-3">
        <div className="text-xs text-on-surface-variant">{t(label)}</div>
        <div className="text-xl font-semibold tabular-nums">{typeof value === "number" && Number.isFinite(value) ? value.toFixed(1) : "—"}</div>
        <div className="text-xs">{t(unit)}</div>
      </div>)}
    </div>
    {state?.running && typeof state.current_mbps === "number" && <div className="text-sm tabular-nums">{t("yandex_speedtest.current")}: {state.current_mbps.toFixed(1)} {t("speedtest.unit_mbps")}</div>}
    {state?.server && <div className="text-xs break-all">{state.server}</div>}
    {state?.quality === "resource_limited" && <p className="text-sm">{t("yandex_speedtest.resource_limited")}</p>}
    {(failed || state?.ok === false) && <p role="alert" className="text-sm text-destructive">{t("yandex_speedtest.failed")}{state?.error ? ": " + state.error : ""}</p>}
    <Button disabled={busy || state === null || state?.error === "not_installed"} onClick={() => void act(state?.running ? "stop" : "start")}>{state?.running ? t("yandex_speedtest.stop") : t("speedtest.run_button")}</Button>
    <p className="text-xs text-on-surface-variant">{t("speedtest.data_cost_notice")}</p>
  </div>;
}
