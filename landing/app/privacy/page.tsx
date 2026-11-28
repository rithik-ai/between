import React from 'react';
import Link from 'next/link';
import { ArrowLeft } from 'lucide-react';

export default function PrivacyPage() {
  return (
    <div className="max-w-3xl mx-auto px-6 py-16">
      <Link
        href="/"
        className="inline-flex items-center gap-2 text-xs font-mono text-secondary hover:text-primary mb-8"
      >
        <ArrowLeft className="w-3.5 h-3.5" /> Back to Sanctuary
      </Link>
      <h1 className="font-serif text-4xl text-primary font-normal mb-6">
        Privacy Policy
      </h1>
      <p className="text-xs font-mono text-secondary mb-10">
        Last updated: November 2026
      </p>

      <div className="space-y-6 text-sm text-secondary leading-relaxed">
        <section>
          <h2 className="font-serif text-xl text-primary font-medium mb-2">
            1. Private by Default
          </h2>
          <p>
            Your thoughts, reflections, diary entries, and photographs are private
            by default. They are never shared publicly or indexed by search engines.
            Between Us uses PostgreSQL Row Level Security (RLS) to enforce strict
            data isolation at the database layer.
          </p>
        </section>

        <section>
          <h2 className="font-serif text-xl text-primary font-medium mb-2">
            2. Selective Companion Sharing
          </h2>
          <p>
            You control who sees what. You can share a reflection with all your
            approved companions or choose specific individuals. You may revoke
            access to any shared entry at any time, immediately removing access for
            the other party.
          </p>
        </section>

        <section>
          <h2 className="font-serif text-xl text-primary font-medium mb-2">
            3. Zero Advertising & No Data Selling
          </h2>
          <p>
            Between Us does not sell your data, train public AI models on your diary
            writings, or display third-party advertisements. We do not track you
            across other websites.
          </p>
        </section>

        <section>
          <h2 className="font-serif text-xl text-primary font-medium mb-2">
            4. Data Erasure
          </h2>
          <p>
            When you delete an entry, comment, photo, or your account, it is
            permanently purged from the primary database and cloud object storage.
          </p>
        </section>
      </div>
    </div>
  );
}
