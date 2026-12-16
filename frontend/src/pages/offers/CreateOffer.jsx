
import { useState } from "react";
import { createOffer } from "../../services/offerService";
import "./CreateOffer.css";

function CreateOffer() {
  const [formData, setFormData] = useState({
    title: "",
    companyName: "",
    description: "",
    location: "",
    contractType: "CDI",
    requiredSkills: "",
    deadline: "",
  });

  const [loading, setLoading] = useState(false);
  const [message, setMessage] = useState("");
  const [error, setError] = useState("");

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
      status: "PUBLISHED",
    };

    try {
      await createOffer(offerData);

      setMessage("Your job offer has been published successfully!");

      setFormData({
        title: "",
        companyName: "",
        description: "",
        location: "",
        contractType: "CDI",
        requiredSkills: "",
        deadline: "",
      });
    } catch (err) {
      setError(err.message || "Something went wrong. Please try again.");
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="create-offer-page">
      <div className="create-offer-card">
        <div className="create-offer-header">
          <h1>Publish a Job Offer</h1>
          <p>Find the right talent for your team.</p>
        </div>

        {message && <div className="success-message">{message}</div>}
        {error && <div className="error-message">{error}</div>}

        <form onSubmit={handleSubmit}>
          <div className="form-group">
            <label htmlFor="title">Job Title *</label>
            <input
              id="title"
              type="text"
              name="title"
              placeholder="e.g. Frontend Developer"
              value={formData.title}
              onChange={handleChange}
              required
            />
          </div>

          <div className="form-group">
            <label htmlFor="companyName">Company Name *</label>
            <input
              id="companyName"
              type="text"
              name="companyName"
              placeholder="Enter your company name"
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
              placeholder="Describe the role, responsibilities and expectations..."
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
              type="text"
              name="location"
              placeholder="e.g. Tunis, Tunisia"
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
              type="text"
              name="requiredSkills"
              placeholder="React, Java, Spring Boot..."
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
            {loading ? "Publishing..." : "Publish Job Offer"}
          </button>
        </form>
      </div>
    </div>
  );
}

export default CreateOffer;
