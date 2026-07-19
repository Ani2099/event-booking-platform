import '@/styles/globals.css';
import { Providers } from '@/components/Providers';
import Navbar from '@/components/Navbar';

export const metadata = {
  title: 'EpicPass | Premium Event Booking Platform',
  description: 'Book seats for concerts, sports, comedy shows, conferences, and festivals with an interactive seat map layout.',
};

export default function RootLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return (
    <html lang="en">
      <head>
        <meta name="viewport" content="width=device-width, initial-scale=1.0" />
      </head>
      <body>
        <Providers>
          <div className="app-layout" style={{ minHeight: '100vh', display: 'flex', flexDirection: 'column' }}>
            <Navbar />
            <main style={{ flex: 1, paddingBottom: '80px' }}>
              {children}
            </main>
            <footer style={{
              textAlign: 'center',
              padding: '24px',
              borderTop: '1px solid var(--border-glass)',
              color: 'var(--text-muted)',
              fontSize: '14px',
              background: 'rgba(11, 15, 25, 0.9)',
              marginTop: '40px'
            }}>
              &copy; {new Date().getFullYear()} EpicPass Technologies. Created with Passion.
            </footer>
          </div>
        </Providers>
      </body>
    </html>
  );
}
