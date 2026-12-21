import { useEffect, useState } from "react";
import { useParams, Link, useNavigate } from "react-router-dom";
import {
  createOffer,
  getOfferById,
  updateOffer,
} from "../../services/offerService";
import "./CreateOffer.css";

const initialForm = {
  title: "",
  companyName: "",
  description: "",
  location: "",
  contractType: "CDI",
  requiredSkills: "",
  deadline: "",
};

function CreateOffer() {
  const { id } = useParams();
  const navigate = useNavigate();
  const isEditMode = Boolean(id);

  const [formData, setFormData] = useState(initialForm);
  const [loading, setLoading] = useState(false);
  const [fetching, setFetching] = useState(isEditMode);
  const [message, setMessage] = useState("");
  const [error, setError] = useState("");

  useEffect(() => {
    if (!isEditMode) return;

    const fetchOffer = async () => {
      try {
        const offer = await getOfferById(id);

        setFormData({
          title: offer.title || "",
          companyName: offer.companyName || "",
          description: offer.description || "",
          location: offer.location || "",
          contractType: offer.contractType || "CDI",
          requiredSkills: Array.isArray(offer.requiredSkills)
            ? offer.requiredSkills.join(", ")
            : "",
          deadline: offer.deadline || "",
          status: offer.status || "PUBLISHED",
        });
      } catch (err) {
        setError(err.message || "Unable to load offer.");
      } finally {
        setFetching(false);
      }
    };

    fetchOffer();
  }, [id, isEditMode]);

  const handleChange = (e) => {
    const { name, value } = e.target;

    setFormData((previous) => ({
      ...previous,
      [name]: value,
    }));
  };

  const handleSubmit = async (e) => {
    e.preventDefault();

    setLoading(true);
    setMessage("");
    setError("");

    const offerData = {
      ...formData,
      requiredSkills: formData.requiredSkills
        .split(",")
        .map((skill) => skill.trim())
        .filter((skill) => skill !== ""),
      deadline: formData.deadline || null,
      status: formData.status || "PUBLISHED",
    };

    try {
      if (isEditMode) {
        await updateOffer(id, offerData);
        setMessage("Job offer updated successfully!");
      } else {
        await createOffer(offerData);
        setMessage("Job offer published successfully!");
        setFormData(initialForm);
      }

      setTimeout(() => {
        navigate("/recruiter-dashboard/offers");
      }, 1000);
    } catch (err) {
      setError(err.message || "Something went wrong.");
    } finally {
      setLoading(false);
    }
  };

  if (fetching) {
    return <p>Loading offer...</p>;
  }

  return (
    <div className="create-offer-page">
      <Link
        to="/recruiter-dashboard/offers"
        className="back-to-dashboard"
      >
        <span className="back-icon">←</span>
        <span className="back-label">Back to My Offers</span>
      </Link>

      <div className="create-offer-card">
        <div className="create-offer-header">
          <h1>{isEditMode ? "Edit Job Offer" : "Publish a Job Offer"}</h1>
          <p>
            {isEditMode
              ? "Update the details of your job offer."
              : "Find the right talent for your team."}
          </p>
        </div>

        {message && <div className="success-message">{message}</div>}
        {error && <div className="error-message">{error}</div>}

        <form onSubmit={handleSubmit}>
          <div className="form-group">
            <label htmlFor="title">Job Title *</label>
            <input
              id="title"
              name="title"
              value={formData.title}
              onChange={handleChange}
              required
            />
          </div>

          <div className="form-group">
            <label htmlFor="companyName">Company Name *</label>
            <input
              id="companyName"
              name="companyName"
              value={formData.companyName}
              onChange={handleChange}
              required
            />
          </div>

          <div className="form-group">
            <label htmlFor="description">Job Description *</label>
            <textarea
              id="description"
              name="description"
              value={formData.description}
              onChange={handleChange}
              rows="5"
              required
            />
          </div>

          <div className="form-group">
            <label htmlFor="location">Location</label>
            <input
              id="location"
              name="location"
              value={formData.location}
              onChange={handleChange}
            />
          </div>

          <div className="form-group">
            <label htmlFor="contractType">Contract Type *</label>
            <select
              id="contractType"
              name="contractType"
              value={formData.contractType}
              onChange={handleChange}
              required
            >
              <option value="CDI">Permanent (CDI)</option>
              <option value="CDD">Fixed-term (CDD)</option>
              <option value="STAGE">Internship</option>
              <option value="FREELANCE">Freelance</option>
              <option value="ALTERNANCE">Work-study</option>
            </select>
          </div>

          <div className="form-group">
            <label htmlFor="requiredSkills">Required Skills *</label>
            <input
              id="requiredSkills"
              name="requiredSkills"
              value={formData.requiredSkills}
              onChange={handleChange}
              required
            />
            <small>Separate skills with commas.</small>
          </div>

          <div className="form-group">
            <label htmlFor="deadline">Application Deadline</label>
            <input
              id="deadline"
              type="date"
              name="deadline"
              value={formData.deadline}
              onChange={handleChange}
            />
          </div>

          <button
            type="submit"
            className="publish-offer-btn"
            disabled={loading}
          >
            {loading
              ? "Saving..."
              : isEditMode
                ? "Save Changes"
                : "Publish Job Offer"}
          </button>
        </form>
      </div>
    </div>
  );
}

export default CreateOffer;
