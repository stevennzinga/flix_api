import Link from 'next/link';

const modules = [
  {
    number: '01',
    title: 'Application server',
    detail: 'Base Next.js App Router avec TypeScript strict.',
    status: 'En place',
  },
  {
    number: '02',
    title: 'Contrats backend',
    detail: 'À définir et vérifier avant l’ajout des routes ou du schéma.',
    status: 'À cadrer',
  },
  {
    number: '03',
    title: 'Supabase Auth et données',
    detail: 'Aucune connexion, table ou migration créée dans ce module.',
    status: 'Non connecté',
  },
] as const;

export default function Home() {
  return (
    <main className="page-shell">
      <header className="topbar">
        <Link className="wordmark" href="/" aria-label="FLIX AFRICA, accueil">
          <span className="wordmark-symbol" aria-hidden="true">F</span>
          <span>FLIX AFRICA</span>
        </Link>
        <span className="module-badge">Fondation backend · Module 1</span>
      </header>

      <section className="hero" aria-labelledby="page-title">
        <p className="eyebrow">PLATEFORME DE STREAMING · BASE SERVEUR</p>
        <h1 id="page-title">Une fondation claire.<br /><span>Des histoires sans limites.</span></h1>
        <p className="hero-copy">
          Le dépôt backend est prêt pour une évolution modulaire avec Next.js et TypeScript.
          Les contrats d’authentification, de données et de vidéo seront introduits après validation
          de leurs exigences — rien n’est supposé dans cette fondation.
        </p>
      </section>

      <section className="module-grid" aria-label="État du module">
        {modules.map((module) => (
          <article className="module-card" key={module.number}>
            <div className="card-topline">
              <span className="module-number">{module.number}</span>
              <span className={module.status === 'En place' ? 'status status-ready' : 'status'}>
                {module.status}
              </span>
            </div>
            <h2>{module.title}</h2>
            <p>{module.detail}</p>
          </article>
        ))}
      </section>

      <footer className="page-footer">
        Cette page ne fournit aucune route d’authentification et ne traite aucune donnée personnelle.
      </footer>
    </main>
  );
}
