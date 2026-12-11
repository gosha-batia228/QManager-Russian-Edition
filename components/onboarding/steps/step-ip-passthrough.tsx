"use client";
import { useTranslation } from "react-i18next";
import { OptionRow } from "../option-row";
import { STEP_HEADING, STEP_DESCRIPTION } from "../shapes";
import { NetworkIcon, RouterIcon } from "lucide-react";

// Never change the network while the setup wizard is in progress.
export function StepIpPassthrough({ selected, onSelect }: {
  selected: boolean;
  onSelect: (value: boolean) => void;
}) {
  const { t } = useTranslation("onboarding");
  return (
    <div className="flex flex-col gap-5">
      <h2 className={STEP_HEADING}>{t("ip_passthrough.heading")}</h2>
      <p className={STEP_DESCRIPTION}>{t("ip_passthrough.description")}</p>
      <div role="radiogroup" aria-label={t("ip_passthrough.heading")} className="flex flex-col gap-2">
        <OptionRow selected={selected} onSelect={() => onSelect(true)} icon={<NetworkIcon className="size-4" />} label={t("ip_passthrough.enable")} detail={t("ip_passthrough.enable_detail")} />
        <OptionRow selected={!selected} onSelect={() => onSelect(false)} icon={<RouterIcon className="size-4" />} label={t("ip_passthrough.keep")} detail={t("ip_passthrough.keep_detail")} />
      </div>
      <p className={STEP_DESCRIPTION}>{t("ip_passthrough.warning")}</p>
    </div>
  );
}
