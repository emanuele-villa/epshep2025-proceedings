#!/usr/bin/env bash
set -euo pipefail

TEX=${1:-proceeding.tex}
BASENAME=${TEX%.tex}

# First LaTeX run
# Ensure input exists and pdflatex is available
if [[ ! -f "$TEX" ]]; then
    printf "Error: input file %s not found\n" "$TEX" >&2
    exit 2
fi
if ! command -v pdflatex >/dev/null 2>&1; then
    printf "Error: pdflatex not found in PATH\n" >&2
    exit 3
fi

_show_log_tail() {
    local f="$BASENAME.log"
    if [[ -f "$f" ]]; then
        printf "\nLast lines of %s:\n" "$f" >&2
        tail -n 200 "$f" >&2
    fi
}

_run_pdflatex() {
    if ! pdflatex -interaction=nonstopmode -halt-on-error "$TEX" >/dev/null 2>&1; then
        printf "Error: pdflatex failed on %s\n" "$TEX" >&2
        _show_log_tail
        exit 4
    fi
}

# First LaTeX run
_run_pdflatex

# If using BibTeX (not needed for thebibliography), run and check
if grep -q '\\bibliography' "$TEX"; then
    if ! command -v bibtex >/dev/null 2>&1; then
        printf "Warning: bibliography detected but bibtex not found; bibliography may be missing\n" >&2
    else
        if ! bibtex "$BASENAME" >/dev/null 2>&1; then
            printf "Error: bibtex failed for %s\n" "$BASENAME" >&2
            [[ -f "$BASENAME.blg" ]] && { printf "\nLast lines of %s.blg:\n" "$BASENAME" >&2; tail -n 200 "$BASENAME.blg" >&2; }
            exit 5
        fi
    fi
fi

# Second and third runs to resolve refs
_run_pdflatex
_run_pdflatex

# Final check that PDF was produced
if [[ ! -f "$BASENAME.pdf" ]]; then
    printf "Error: PDF not produced (%s.pdf missing)\n" "$BASENAME" >&2
    _show_log_tail
    exit 6
fi

printf "Build finished: %s.pdf\n" "$BASENAME"
