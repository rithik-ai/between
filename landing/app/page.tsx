import React from 'react';
import Link from 'next/link';
import {
  BookOpen,
  Camera,
  Users,
  ShieldCheck,
  Check,
  Sparkles,
  ArrowRight,
  Heart,
  Feather,
  Lock,
} from 'lucide-react';

export default function LandingPage() {
  const appWebUrl = process.env.NEXT_PUBLIC_APP_URL || 'https://between.app';

  return (
    <div className="flex flex-col min-h-screen">
      {/* ── Top Navigation ──────────────────────────────────────────────── */}
      <header className="border-b border-border/80 sticky top-0 bg-background/90 backdrop-blur-md z-50">
        <div className="max-w-6xl mx-auto px-6 h-18 flex items-center justify-between">
          <Link href="/" className="flex items-center gap-3 group">
            <div className="w-9 h-9 rounded-xl bg-primary text-card flex items-center justify-center font-serif text-lg font-bold shadow-xs">
              B
            </div>
            <div>
              <span className="font-serif text-xl font-bold tracking-tight text-primary">
                Between Us
              </span>
              <span className="hidden sm:inline-block ml-2 text-xs uppercase tracking-widest text-secondary font-mono">
                Sanctuary
              </span>
            </div>
          </Link>

          <nav className="flex items-center gap-4 sm:gap-6">
            <Link
              href="#philosophy"
              className="text-sm text-secondary hover:text-primary transition-colors hidden md:inline-block"
            >
              Philosophy
            </Link>
            <Link
              href="#features"
              className="text-sm text-secondary hover:text-primary transition-colors hidden md:inline-block"
            >
              Features
            </Link>
            <Link
              href="#how-it-works"
              className="text-sm text-secondary hover:text-primary transition-colors hidden md:inline-block"
            >
              How it works
            </Link>
            <Link
              href={`${appWebUrl}/login`}
              className="text-sm font-medium text-primary hover:text-accent transition-colors px-3 py-1.5"
            >
              Sign In
            </Link>
            <Link
              href={`${appWebUrl}/register`}
              className="text-sm font-medium bg-primary text-card px-4 py-2 rounded-full hover:bg-primary/90 transition-all shadow-xs"
            >
              Get Started
            </Link>
          </nav>
        </div>
      </header>

      {/* ── Hero Section ────────────────────────────────────────────────── */}
      <section className="pt-20 pb-24 px-6 relative overflow-hidden">
        <div className="max-w-4xl mx-auto text-center">
          <div className="inline-flex items-center gap-2 px-3.5 py-1.5 rounded-full bg-surface border border-border text-xs font-mono tracking-wider text-secondary uppercase mb-8">
            <Sparkles className="w-3.5 h-3.5 text-accent" />
            A Quiet Digital Sanctuary
          </div>

          <h1 className="font-serif text-5xl sm:text-6xl md:text-7xl font-normal tracking-tight text-primary leading-[1.12] mb-8">
            Your thoughts. <br />
            Your memories. <br />
            <span className="italic text-accent">Your people.</span>
          </h1>

          <p className="text-lg sm:text-xl text-secondary max-w-2xl mx-auto leading-relaxed mb-10 font-normal">
            A quiet space to write about life, hold on to memories, and share what
            matters with the people you trust.
          </p>

          <div className="flex flex-col sm:flex-row items-center justify-center gap-4 mb-10">
            <Link
              href={`${appWebUrl}/register`}
              className="w-full sm:w-auto inline-flex items-center justify-center gap-2 px-8 py-3.5 rounded-full bg-primary text-card font-medium text-base hover:bg-primary/90 transition-all shadow-sm"
            >
              Begin Your Diary
              <ArrowRight className="w-4 h-4" />
            </Link>
            <Link
              href={`${appWebUrl}/login`}
              className="w-full sm:w-auto inline-flex items-center justify-center gap-2 px-8 py-3.5 rounded-full bg-card border border-border text-primary font-medium text-base hover:bg-surface transition-all"
            >
              Sign In to Sanctuary
            </Link>
          </div>

          <div className="flex items-center justify-center gap-6 text-xs text-secondary font-mono tracking-wide">
            <span className="flex items-center gap-1.5">
              <ShieldCheck className="w-4 h-4 text-accent" /> Private by default
            </span>
            <span>•</span>
            <span>No public feeds</span>
            <span>•</span>
            <span>Zero vanity metrics</span>
          </div>
        </div>
      </section>

      {/* ── Product Philosophy ──────────────────────────────────────────── */}
      <section id="philosophy" className="py-16 px-6 bg-surface/50 border-y border-border">
        <div className="max-w-4xl mx-auto">
          <div className="text-xs uppercase tracking-widest font-mono text-secondary mb-3">
            Product Philosophy
          </div>
          <h2 className="font-serif text-3xl sm:text-4xl text-primary font-normal mb-6">
            Not a social feed. A sacred archive.
          </h2>
          <div className="grid md:grid-cols-2 gap-8 text-secondary leading-relaxed text-base">
            <p>
              Between is intentionally crafted without infinite feeds, reels,
              algorithms, or follower counts. In an era where digital life is
              optimized for attention and public performance, Between exists as a
              safe harbor for honest thoughts and private recollection.
            </p>
            <p>
              Everything you create is private by default. When you choose to
              share, you share intentionally with chosen companions—not for likes
              or applause, but for genuine intimacy and mutual presence.
            </p>
          </div>
        </div>
      </section>

      {/* ── Core Features ───────────────────────────────────────────────── */}
      <section id="features" className="py-24 px-6 max-w-6xl mx-auto w-full">
        <div className="text-center max-w-2xl mx-auto mb-16">
          <div className="text-xs uppercase tracking-widest font-mono text-secondary mb-3">
            Crafted with Intent
          </div>
          <h2 className="font-serif text-4xl text-primary font-normal">
            Everything your personal sanctuary needs
          </h2>
        </div>

        <div className="grid md:grid-cols-3 gap-8">
          {/* Feature 1 */}
          <div className="bg-card border border-border p-8 rounded-2xl flex flex-col justify-between hover:shadow-xs transition-all">
            <div>
              <div className="w-12 h-12 rounded-xl bg-surface border border-border flex items-center justify-center text-primary mb-6">
                <BookOpen className="w-6 h-6 text-accent" />
              </div>
              <span className="text-xs font-mono uppercase tracking-wider text-secondary">
                Personal Diary
              </span>
              <h3 className="font-serif text-2xl text-primary font-normal mt-2 mb-3">
                Writing Sanctuary
              </h3>
              <p className="text-secondary text-sm leading-relaxed mb-6">
                Distraction-free editorial canvas with emotional climate moods,
                autosaving cloud drafts, and rich multi-photo thought attachments.
              </p>
            </div>
            <ul className="space-y-2.5 text-xs text-primary/90 border-t border-border/60 pt-6">
              <li className="flex items-center gap-2">
                <Check className="w-4 h-4 text-accent shrink-0" /> Encrypted & private by default
              </li>
              <li className="flex items-center gap-2">
                <Check className="w-4 h-4 text-accent shrink-0" /> Emotional moods (Calm, Joy, Reflective)
              </li>
              <li className="flex items-center gap-2">
                <Check className="w-4 h-4 text-accent shrink-0" /> Calendar archives & full-text search
              </li>
            </ul>
          </div>

          {/* Feature 2 */}
          <div className="bg-card border border-border p-8 rounded-2xl flex flex-col justify-between hover:shadow-xs transition-all">
            <div>
              <div className="w-12 h-12 rounded-xl bg-surface border border-border flex items-center justify-center text-primary mb-6">
                <Camera className="w-6 h-6 text-accent" />
              </div>
              <span className="text-xs font-mono uppercase tracking-wider text-secondary">
                Visual Archive
              </span>
              <h3 className="font-serif text-2xl text-primary font-normal mt-2 mb-3">
                Memories & On This Day
              </h3>
              <p className="text-secondary text-sm leading-relaxed mb-6">
                Preserve dates, locations, high-resolution photographs, and stories.
                Revisit past years through authentic anniversary reflections.
              </p>
            </div>
            <ul className="space-y-2.5 text-xs text-primary/90 border-t border-border/60 pt-6">
              <li className="flex items-center gap-2">
                <Check className="w-4 h-4 text-accent shrink-0" /> Chronological timeline by month & year
              </li>
              <li className="flex items-center gap-2">
                <Check className="w-4 h-4 text-accent shrink-0" /> "On This Day" nostalgic reminders
              </li>
              <li className="flex items-center gap-2">
                <Check className="w-4 h-4 text-accent shrink-0" /> Cloud object storage with private access
              </li>
            </ul>
          </div>

          {/* Feature 3 */}
          <div className="bg-card border border-border p-8 rounded-2xl flex flex-col justify-between hover:shadow-xs transition-all">
            <div>
              <div className="w-12 h-12 rounded-xl bg-surface border border-border flex items-center justify-center text-primary mb-6">
                <Users className="w-6 h-6 text-accent" />
              </div>
              <span className="text-xs font-mono uppercase tracking-wider text-secondary">
                Private Sharing
              </span>
              <h3 className="font-serif text-2xl text-primary font-normal mt-2 mb-3">
                Intimate Circle
              </h3>
              <p className="text-secondary text-sm leading-relaxed mb-6">
                Connect exclusively with accepted companions. Share reflections with
                everyone in your circle or specifically selected companions.
              </p>
            </div>
            <ul className="space-y-2.5 text-xs text-primary/90 border-t border-border/60 pt-6">
              <li className="flex items-center gap-2">
                <Check className="w-4 h-4 text-accent shrink-0" /> Granular per-entry permission toggles
              </li>
              <li className="flex items-center gap-2">
                <Check className="w-4 h-4 text-accent shrink-0" /> Gentle emotion reactions (Hug, Warmth)
              </li>
              <li className="flex items-center gap-2">
                <Check className="w-4 h-4 text-accent shrink-0" /> Revoke sharing permissions at any moment
              </li>
            </ul>
          </div>
        </div>
      </section>

      {/* ── How It Works ────────────────────────────────────────────────── */}
      <section id="how-it-works" className="py-20 px-6 bg-surface/30 border-y border-border">
        <div className="max-w-4xl mx-auto">
          <div className="text-center max-w-xl mx-auto mb-14">
            <div className="text-xs uppercase tracking-widest font-mono text-secondary mb-3">
              Simplicity
            </div>
            <h2 className="font-serif text-3xl sm:text-4xl text-primary font-normal">
              How Between works
            </h2>
          </div>

          <div className="grid sm:grid-cols-3 gap-6">
            <div className="bg-card p-6 rounded-xl border border-border">
              <div className="text-2xl font-serif text-accent font-bold mb-3">01</div>
              <h4 className="font-serif text-lg font-medium text-primary mb-2">
                Write & Capture
              </h4>
              <p className="text-xs text-secondary leading-relaxed">
                Record your daily thoughts, feelings, and photos in your personal
                volume. It stays private to you.
              </p>
            </div>

            <div className="bg-card p-6 rounded-xl border border-border">
              <div className="text-2xl font-serif text-accent font-bold mb-3">02</div>
              <h4 className="font-serif text-lg font-medium text-primary mb-2">
                Add Close People
              </h4>
              <p className="text-xs text-secondary leading-relaxed">
                Connect with only your partner, closest friends, or family by their
                unique username.
              </p>
            </div>

            <div className="bg-card p-6 rounded-xl border border-border">
              <div className="text-2xl font-serif text-accent font-bold mb-3">03</div>
              <h4 className="font-serif text-lg font-medium text-primary mb-2">
                Share With Purpose
              </h4>
              <p className="text-xs text-secondary leading-relaxed">
                Whenever you feel like sharing an entry or photo, choose who gets to
                see it. Revoke access anytime.
              </p>
            </div>
          </div>
        </div>
      </section>

      {/* ── Bottom Call to Action ───────────────────────────────────────── */}
      <section className="py-24 px-6">
        <div className="max-w-3xl mx-auto bg-card border border-border rounded-3xl p-10 sm:p-14 text-center shadow-xs">
          <div className="w-12 h-12 rounded-full bg-surface border border-border flex items-center justify-center mx-auto mb-6">
            <Feather className="w-6 h-6 text-accent" />
          </div>
          <h2 className="font-serif text-3xl sm:text-4xl text-primary font-normal mb-4">
            Begin your quiet digital archive.
          </h2>
          <p className="text-secondary max-w-lg mx-auto text-sm sm:text-base mb-8">
            Free for personal journaling. No advertising, no data selling, and no
            algorithmic intrusion.
          </p>
          <div className="flex flex-col sm:flex-row items-center justify-center gap-4">
            <Link
              href={`${appWebUrl}/register`}
              className="w-full sm:w-auto inline-flex items-center justify-center px-8 py-3.5 rounded-full bg-primary text-card font-medium text-sm hover:bg-primary/90 transition-all shadow-xs"
            >
              Create Free Account
            </Link>
            <Link
              href={`${appWebUrl}/download`}
              className="w-full sm:w-auto inline-flex items-center justify-center px-8 py-3.5 rounded-full bg-surface border border-border text-primary font-medium text-sm hover:bg-surface/80 transition-all"
            >
              Download Android APK
            </Link>
          </div>
        </div>
      </section>

      {/* ── Footer ──────────────────────────────────────────────────────── */}
      <footer className="mt-auto border-t border-border py-12 px-6 bg-background">
        <div className="max-w-6xl mx-auto flex flex-col sm:flex-row items-center justify-between gap-6 text-xs text-secondary">
          <div className="flex items-center gap-2">
            <span className="font-serif font-bold text-primary text-sm">Between Us</span>
            <span>—</span>
            <span>© 2026. All rights reserved.</span>
          </div>

          <div className="flex items-center gap-6">
            <Link href="/privacy" className="hover:text-primary transition-colors">
              Privacy Policy
            </Link>
            <Link href="/terms" className="hover:text-primary transition-colors">
              Terms of Service
            </Link>
            <a href="mailto:support@between.app" className="hover:text-primary transition-colors">
              Contact Support
            </a>
          </div>
        </div>
      </footer>
    </div>
  );
}
