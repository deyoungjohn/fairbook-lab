'use client';

import { useId } from 'react';

export interface SwitchProps {
  checked: boolean;
  onChange: (checked: boolean) => void;
  label?: string;
  description?: string;
  ariaLabel?: string;
  disabled?: boolean;
  size?: 'sm' | 'md';
  className?: string;
}

/**
 * Liquid Glass Toggle Switch
 * Translucent glass track with inner specular rim, #2a8ffa active fill,
 * spring-eased thumb glide, and tactile press feedback.
 */
export function Switch({
  checked,
  onChange,
  label,
  description,
  ariaLabel,
  disabled = false,
  size = 'md',
  className = '',
}: SwitchProps) {
  const id = useId();
  const isSmall = size === 'sm';

  const trackDims = isSmall ? 'h-6 w-11' : 'h-7 w-12';
  const thumbDims = isSmall ? 'h-4.5 w-4.5' : 'h-5 w-5';
  const thumbTranslate = checked
    ? isSmall
      ? 'translate-x-5'
      : 'translate-x-5'
    : 'translate-x-0.5';

  const control = (
    <button
      id={id}
      type="button"
      role="switch"
      aria-checked={checked}
      aria-label={label ? undefined : ariaLabel}
      disabled={disabled}
      onClick={() => !disabled && onChange(!checked)}
      className={`group relative inline-flex shrink-0 cursor-pointer items-center rounded-full border p-0.5 backdrop-blur-md transition-[background-color,border-color,box-shadow] duration-200 ease-out focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[#2a8ffa] focus-visible:ring-offset-2 focus-visible:ring-offset-white disabled:cursor-not-allowed disabled:opacity-50 dark:focus-visible:ring-offset-black ${trackDims} ${
        checked
          ? 'border-[#2a8ffa]/60 bg-[#2a8ffa]/90 shadow-[inset_0_1px_1px_rgba(255,255,255,0.45),0_2px_10px_rgba(42,143,250,0.35)]'
          : 'border-slate-300/70 bg-slate-200/70 shadow-[inset_0_1px_2px_rgba(15,23,42,0.08)] dark:border-white/15 dark:bg-white/10 dark:shadow-[inset_0_1px_1px_rgba(255,255,255,0.12)]'
      }`}
    >
      <span
        aria-hidden="true"
        className={`pointer-events-none inline-block rounded-full bg-white shadow-[0_2px_6px_rgba(0,0,0,0.22),inset_0_1px_0.5px_rgba(255,255,255,0.9)] transition-transform duration-200 ease-[cubic-bezier(0.22,1,0.36,1)] group-active:scale-x-110 motion-reduce:transition-none ${thumbDims} ${thumbTranslate}`}
      />
    </button>
  );

  if (!label && !description) {
    return <span className={`inline-flex items-center ${className}`}>{control}</span>;
  }

  return (
    <div className={`inline-flex items-center gap-3 ${className}`}>
      {control}
      <label
        htmlFor={id}
        className={`select-none ${disabled ? 'cursor-not-allowed opacity-50' : 'cursor-pointer'}`}
      >
        {label && (
          <span className="block text-xs font-semibold text-slate-900 dark:text-white">
            {label}
          </span>
        )}
        {description && (
          <span className="block text-[11px] text-slate-500 dark:text-neutral-400">
            {description}
          </span>
        )}
      </label>
    </div>
  );
}
