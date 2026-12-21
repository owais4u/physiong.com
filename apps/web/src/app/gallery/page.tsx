import Image from "next/image";

const galleryItems = [
  { src: "/images/clinic-treatment-room.jpg", alt: "Physiotherapy treatment room at CRIBS Hospital", title: "Physiotherapy treatment room", detail: "A welcoming space for assessment and rehabilitation." },
  { src: "/images/physiotherapy-assessment.jpg", alt: "Physiotherapist guiding a patient through a balance assessment", title: "Movement assessment", detail: "Care shaped around movement, comfort and individual goals." },
  { src: "/images/dr-khushnoor-alam-profile.jpeg", alt: "Dr. Khushnoor Alam PT at CNBC TV18 HealthX Elevate 2026", title: "Dr. Khushnoor Alam PT", detail: "Senior Physiotherapist · Manual Therapist · Chiropractor." },
  { src: "/images/dr-khushnoor-alam-portrait.jpeg", alt: "Portrait of Dr. Khushnoor Alam PT", title: "Your physiotherapist", detail: "More than 20 years of physiotherapy and rehabilitation experience." },
];

export default function GalleryPage() {
  return (
    <main className="directory-page section">
      <div className="container">
        <span className="eyebrow">PhysioNG at CRIBS Hospital</span>
        <h1>Gallery</h1>
        <p className="directory-intro">Meet the care team and explore the spaces and approach behind patient-centred physiotherapy in Jasola, New Delhi.</p>
        <div className="gallery-grid">{galleryItems.map((item) => <figure className="gallery-card" key={item.src}><div className="gallery-image"><Image src={item.src} alt={item.alt} fill sizes="(max-width: 700px) 100vw, (max-width: 1000px) 50vw, 33vw" /></div><figcaption><strong>{item.title}</strong><span>{item.detail}</span></figcaption></figure>)}</div>
      </div>
    </main>
  );
}
