import React from 'react';
import Link from 'next/link';
import { ArrowLeft } from 'lucide-react';

export default function TermsPage() {
  return (
    <div className="max-w-3xl mx-auto px-6 py-16">
      <Link
        href="/"
        className="inline-flex items-center gap-2 text-xs font-mono text-secondary hover:text-primary mb-8"
      >
        <ArrowLeft className="w-3.5 h-3.5" /> Back to Sanctuary
      </Link>
      <h1 className="font-serif text-4xl text-primary font-normal mb-6">
        Terms of Service
      </h1>
      <p className="text-xs font-mono text-secondary mb-10">
        Last updated: November 2026
      </p>

      <div className="space-y-6 text-sm text-secondary leading-relaxed">
        <section>
          <h2 className="font-serif text-xl text-primary font-medium mb-2">
            1. Purpose of Between Us
          </h2>
          <p>
            Between Us is provided as an intimate, respectful personal digital diary
            and private memory-sharing platform. By using the service, you agree to
            use it solely for legitimate personal journaling and consensual,
            respectful communication with companions.
          </p>
        </section>

        <section>
          <h2 className="font-serif text-xl text-primary font-medium mb-2">
            2. Account Security
          </h2>
          <p>
            You are responsible for safeguarding your login credentials. We recommend
            using a strong, unique password and keeping your email account secure.
          </p>
        </section>

        <section>
          <h2 className="font-serif text-xl text-primary font-medium mb-2">
            3. Community Standards
          </h2>
          <p>
            Any harassment, stalking, non-consensual sharing of private imagery, or
            unlawful activities within the companion circle will lead to immediate
            account termination.
          </p>
        </section>
      </div>
    </div>
  );
}
