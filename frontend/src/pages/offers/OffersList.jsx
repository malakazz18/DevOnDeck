
import { useEffect, useState } from "react";
import { getMyOffers } from "../../services/offerService";
import "./OfferLists.css";
function OffersList() {
  const [offers, setOffers] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");

  useEffect(() => {
    const fetchOffers = async () => {
      try {
        const data = await getMyOffers();
        setOffers(Array.isArray(data) ? data : []);
      } catch (err) {
        setError(err.message || "Unable to load your job offers.");
      } finally {
        setLoading(false);
      }
    };

    fetchOffers();
  }, []);

  return (
    <div className="offers-list-page">
      <div className="offers-list-container">
        <div className="offers-list-header">
          <div>
            <h1>My Job Offers</h1>
            <p>Manage and track the job offers you have published.</p>
          </div>

          <a href="/recruiter-dashboard/create" className="create-offer-link">
            + Create New Offer
          </a>
        </div>

        {loading && <p className="offers-message">Loading your offers...</p>}

        {error && <p className="offers-error">{error}</p>}

        {!loading && !error && offers.length === 0 && (
          <div className="empty-offers">
            <h2>No job offers yet</h2>
            <p>You haven't published any job offers.</p>
            <a href="/recruiter-dashboard/create">
              Publish your first offer
            </a>
          </div>
        )}

        {!loading && !error && offers.length > 0 && (
          <div className="offers-grid">
            {offers.map((offer) => (
              <div className="offer-card" key={offer.id}>
                <div className="offer-card-header">
                  <h2>{offer.title}</h2>
                  <span
                    className={`offer-status ${(
                      offer.status || "DRAFT"
                    ).toLowerCase()}`}
                  >
                    {offer.status || "DRAFT"}
                  </span>
                </div>

                <p className="offer-company">{offer.companyName}</p>

                <p className="offer-description">
                  {offer.description}
                </p>

                <div className="offer-details">
                  <span>📍 {offer.location || "Location not specified"}</span>
                  <span>💼 {offer.contractType}</span>
                </div>

                {offer.requiredSkills && (
                  <div className="offer-skills">
                    {offer.requiredSkills.map((skill, index) => (
                      <span key={index}>{skill}</span>
                    ))}
                  </div>
                )}

                {offer.deadline && (
                  <p className="offer-deadline">
                    Application deadline: {offer.deadline}
                  </p>
                )}
              </div>
            ))}
          </div>
        )}
      </div>
    </div>
  );
}

export default OffersList;
