import { useEffect, useState } from "react";
import {
  changeOfferStatus,
  deleteOffer,
  getMyOffers,
} from "../../services/offerService";
import "./OfferLists.css";
import { Link } from "react-router-dom";

function OffersList() {
  const [offers, setOffers] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");
  const [deletingId, setDeletingId] = useState(null);
  const [updatingStatusId, setUpdatingStatusId] = useState(null);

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

  const handleDelete = async (id) => {
    const confirmed = window.confirm(
      "Are you sure you want to delete this job offer?"
    );

    if (!confirmed) return;

    try {
      setDeletingId(id);
      setError("");

      await deleteOffer(id);

      setOffers((previous) =>
        previous.filter((offer) => offer.id !== id)
      );
    } catch (err) {
      setError(err.message || "Unable to delete this offer.");
    } finally {
      setDeletingId(null);
    }
  };

  const handleStatusChange = async (offer) => {
    const nextStatus = offer.status === "PUBLISHED" ? "CLOSED" : "PUBLISHED";

    try {
      setUpdatingStatusId(offer.id);
      setError("");
      const updatedOffer = await changeOfferStatus(offer.id, nextStatus);
      setOffers((previous) =>
        previous.map((item) =>
          item.id === offer.id ? { ...item, ...updatedOffer } : item
        )
      );
    } catch (err) {
      setError(err.message || "Unable to update this offer status.");
    } finally {
      setUpdatingStatusId(null);
    }
  };

  return (
    <div className="offers-list-page">
      <Link to="/recruiter-dashboard" className="back-to-dashboard">
        <span>←</span> Back to Dashboard
      </Link>

      <div className="offers-list-container">
        <div className="offers-list-header">
          <div>
            <h1>My Job Offers</h1>
            <p>Manage and track the job offers you have published.</p>
          </div>

          <Link
            to="/recruiter-dashboard/create"
            className="create-offer-link"
          >
            + Create New Offer
          </Link>
        </div>

        {loading && (
          <p className="offers-message">Loading your offers...</p>
        )}

        {error && <p className="offers-error">{error}</p>}

        {!loading && !error && offers.length === 0 && (
          <div className="empty-offers">
            <h2>No job offers yet</h2>
            <p>You haven't published any job offers.</p>
            <Link to="/recruiter-dashboard/create">
              Publish your first offer
            </Link>
          </div>
        )}

        {!loading && offers.length > 0 && (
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
                  <span>
                    📍 {offer.location || "Location not specified"}
                  </span>
                  <span>💼 {offer.contractType}</span>
                </div>

                {offer.requiredSkills &&
                  offer.requiredSkills.length > 0 && (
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

                <div className="offer-actions">
                  <Link
                    to={`/recruiter-dashboard/offers/${offer.id}/edit`}
                    className="edit-offer-btn"
                  >
                    Edit
                  </Link>

                  <button
                    type="button"
                    className="offer-status-btn"
                    onClick={() => handleStatusChange(offer)}
                    disabled={updatingStatusId === offer.id}
                  >
                    {updatingStatusId === offer.id
                      ? "Updating..."
                      : offer.status === "PUBLISHED"
                        ? "Close offer"
                        : "Republish"}
                  </button>

                  <button
                    type="button"
                    className="delete-offer-btn"
                    onClick={() => handleDelete(offer.id)}
                    disabled={deletingId === offer.id}
                  >
                    {deletingId === offer.id ? "Deleting..." : "Delete"}
                  </button>
                </div>
              </div>
            ))}
          </div>
        )}
      </div>
    </div>
  );
}

export default OffersList;
