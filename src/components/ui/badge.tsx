import * as React from "react";
import { classNames } from "./utils";

export function Badge({ className, variant = "neutral", ...props }: React.HTMLAttributes<HTMLDivElement> & { variant?: "primary" | "secondary" | "success" | "warning" | "danger" }) {
  const variants = {
    primary: "bg-primary text-primary-foreground",
    secondary: "bg-neutral-200 text-neutral-900",
    success: "bg-emerald-100 text-emerald-700",
    warning: "bg-amber-100 text-amber-700",
    danger: "bg-red-100 text-red-700",
  };

  return (
    <div
      {...props}
      className={classNames(
        "inline-flex items-center rounded-full px-2.5 py-0.5 text-xs font-semibold transition-colors",
        variants[variant],
        className
      )}
    />
  );
}
