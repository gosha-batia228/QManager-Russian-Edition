"use client";

import { useCallback, useEffect, useRef, useState } from "react";
import { useTranslation } from "react-i18next";
import { Button } from "@/components/ui/button";
import { Card, CardHeader, CardTitle, CardDescription, CardContent } from "@/components/ui/card";
import { authFetch } from "@/lib/auth-fetch";
import { PAGE_ROOT, PAGE_HEAD } from "./shapes";

const endpoint = "/cgi-bin/quecmanager/network/ip_passthrough.sh";
type Mode = "eth" | "disabled";
type Data = { success: boolean; passthrough_mode: string; ippt_nat: string; transaction: string; active: string };

export default function IPPassthroughComponent() {
  const { t } = useTranslation("common");
  const k = "ipPassthrough.simple.";
  const [data, setData] = useState<Data | null>(null);
  const [error, setError] = useState(false);
  const [busy, setBusy] = useState(false);
  const [choice, setChoice] = useState<Mode | null>(null);
  const inFlight = useRef(false);

  const refresh = useCallback(async () => {
    if (inFlight.current) return;
    inFlight.current = true;
    try {
      const response = await authFetch(endpoint, { cache: "no-store", signal: AbortSignal.timeout(10000) });
      const value = await response.json() as Data;
      if (!response.ok || !value.success) throw new Error("read");
      setData(value);
      setError(false);
    } catch { setError(true); }
    finally { inFlight.current = false; }
  }, []);
  useEffect(() => {
    void refresh();
    const timer = setInterval(() => void refresh(), 4000);
    return () => clearInterval(timer);
  }, [refresh]);

  const post = async (action: "apply" | "confirm", mode?: Mode) => {
    setBusy(true);
    setError(false);
    setChoice(null);
    // The response can disappear as the Ethernet link changes. Never retry a write automatically.
    try {
      const response = await authFetch(endpoint, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ action, passthrough_mode: mode }),
        signal: AbortSignal.timeout(15000),
      });
      const result = await response.json();
      if (!response.ok || !result.success) throw new Error("write");
    } catch { setError(true); }
    finally { setBusy(false); void refresh(); }
  };
  const transaction = data?.transaction ?? "idle";
  const pending = transaction === "applying" || transaction === "awaiting_confirmation";
  const known = data?.passthrough_mode === "eth" || data?.passthrough_mode === "disabled";
  const safe = known && (data?.ippt_nat === "1" || data?.ippt_nat === "0") && !error && !busy && !pending && transaction !== "rollback_failed";
  return (
    <div className={PAGE_ROOT}>
      <div className={PAGE_HEAD.TITLES}>
        <h1 className={PAGE_HEAD.TITLE}>{t(k + "title")}</h1>
        <p className={PAGE_HEAD.DESC}>{t(k + "description")}</p>
      </div>
      <Card>
        <CardHeader>
          <CardTitle>{t(k + "state")}: {t(k + (data?.passthrough_mode === "eth" ? "enabled" : data?.passthrough_mode === "disabled" ? "disabled" : "unknown"))}</CardTitle>
          <CardDescription>{t(k + "link")}: {t(k + (data?.active === "active" ? "active" : data?.active === "inactive" ? "inactive" : "unknown"))}</CardDescription>
          <CardDescription>{t(k + "nat")}: {data?.ippt_nat === "1" ? t(k + "enabled") : data?.ippt_nat === "0" ? t(k + "disabled") : t(k + "unknown")}</CardDescription>
        </CardHeader>
        <CardContent className="flex flex-col gap-4">
          <div className="flex flex-wrap gap-2">
            <Button disabled={!safe || (data?.passthrough_mode === "eth" && data.ippt_nat === "1")} onClick={() => setChoice("eth")}>{t(k + "enable")}</Button>
            <Button variant="outline" disabled={!safe || (data?.passthrough_mode === "disabled" && data.ippt_nat === "1")} onClick={() => setChoice("disabled")}>{t(k + "disable")}</Button>
          </div>
          {choice && <div className="flex flex-col gap-2" role="alert">
            <p>{t(k + "warning")}</p>
            <div className="flex gap-2"><Button onClick={() => void post("apply", choice)}>{t(k + "apply")}</Button><Button variant="outline" onClick={() => setChoice(null)}>{t(k + "cancel")}</Button></div>
          </div>}
          {pending && <p role="status">{t(k + "pending")}</p>}
          {transaction === "awaiting_confirmation" && <div className="flex flex-col gap-2">
            <p>{t(k + "verify")}</p>
            <Button disabled={busy || error || (data?.passthrough_mode === "eth" && data.active !== "active")} onClick={() => void post("confirm")}>{t(k + "confirm")}</Button>
          </div>}
          {transaction === "rolled_back" && <p role="status">{t(k + "rolled_back")}</p>}
          {(transaction === "rollback_failed" || transaction === "failed") && <p role="alert">{t(k + "failed")}</p>}
          {error && <p role="alert">{t(k + "read_error")}</p>}
          {!known && !pending && data && <p>{t(k + "unsupported")}</p>}
        </CardContent>
      </Card>
    </div>
  );
}
