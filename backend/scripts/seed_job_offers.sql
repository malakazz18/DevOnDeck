-- Optional PostgreSQL sample data. Run after the five example.test recruiters exist.
BEGIN;
WITH sample(company, title, contract, description, skills) AS (
    VALUES
    ('Zembra Payments', 'Backend Engineer, Payments', 'CDI',
     'Build the service that reconciles card payments with merchant payouts. You will design idempotent APIs, investigate settlement discrepancies and write integration tests for retries.',
     ARRAY['Java', 'Spring Boot', 'PostgreSQL', 'Docker', 'JUnit']),
    ('Zembra Payments', 'Fraud Analytics Engineer', 'CDI',
     'Model transaction patterns for the risk team. Build daily data quality checks, automate the review queue and track how often new rules flag genuine payments.',
     ARRAY['Python', 'SQL', 'pandas', 'Airflow', 'PostgreSQL']),
    ('Carthage Routes', 'Flutter Developer, Driver App', 'CDI',
     'Help drivers plan stops and record proof of delivery when coverage is unreliable. Build offline maps and synchronize queued updates when the phone reconnects.',
     ARRAY['Dart', 'Flutter', 'Riverpod', 'SQLite', 'Google Maps']),
    ('Carthage Routes', 'Dispatch Platform Engineer', 'CDD',
     'Connect the dispatch console to live vehicle events. Implement route updates, guard against duplicate deliveries and monitor message processing during peak hours.',
     ARRAY['Java', 'Spring Boot', 'RabbitMQ', 'SQL', 'Kubernetes']),
    ('Jasmin Learning', 'Frontend Engineer, Learning Platform', 'CDI',
     'Build accessible lessons, practice quizzes and progress reports. Work with educators to test keyboard navigation and make sure courses work on low-cost phones.',
     ARRAY['TypeScript', 'React', 'Next.js', 'Accessibility', 'Playwright']),
    ('Jasmin Learning', 'Mobile Learning Intern', 'STAGE',
     'Pair with a mobile engineer to build downloadable lessons and a progress tracker. Test playback on Android devices and improve the experience on slow networks.',
     ARRAY['Flutter', 'Dart', 'Firebase', 'Git']),
    ('Cap Serrat Analytics', 'Renewable Energy Data Engineer', 'CDI',
     'Turn wind and solar sensor readings into reliable production reports. Design incremental pipelines, flag missing measurements and maintain dashboards for site operators.',
     ARRAY['Python', 'SQL', 'Airflow', 'dbt', 'Power BI']),
    ('Cap Serrat Analytics', 'Energy Monitoring UI Developer', 'FREELANCE',
     'Deliver an interactive dashboard for comparing turbine output across sites. Build reusable time-series charts and add browser tests for date and location filters.',
     ARRAY['React', 'TypeScript', 'CSS', 'Playwright', 'D3.js']),
    ('Medina Stock', 'Full-Stack Developer, Inventory', 'CDI',
     'Develop stock transfers and purchase order screens for independent retailers. Add validation for concurrent warehouse updates and cover the reconciliation rules with tests.',
     ARRAY['C#', 'ASP.NET Core', 'Angular', 'SQL Server', 'xUnit']),
    ('Medina Stock', 'Retail Integrations Developer', 'CDD',
     'Connect point-of-sale systems to the inventory service. Build versioned endpoints, automate import checks and help support teams investigate failed catalog updates.',
     ARRAY['C#', 'REST APIs', 'SQL', 'Azure DevOps', 'Docker'])
), inserted AS (
    INSERT INTO job_offers (company_name, title, contract_type, description, location,
                            recruiter_id, status, created_at, updated_at)
    SELECT r.company_name, s.title, s.contract, s.description, r.location,
           r.user_id, 'PUBLISHED', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
    FROM sample s
    JOIN recruiter_profiles r ON r.company_name = s.company
    JOIN users u ON u.id = r.user_id AND u.role = 'RECRUITER' AND u.email LIKE '%@example.test'
    WHERE NOT EXISTS (
        SELECT 1 FROM job_offers o WHERE o.recruiter_id = r.user_id AND lower(o.title) = lower(s.title)
    )
    RETURNING id, title, company_name
)
INSERT INTO job_offer_skills (offer_id, skill)
SELECT i.id, unnest(s.skills)
FROM inserted i JOIN sample s ON s.company = i.company_name AND s.title = i.title;
COMMIT;
