# In development the Angular dev server proxies /api to Rails, so CORS is only
# needed when the frontend is served from another origin (FRONTEND_URL).
Rails.application.config.middleware.insert_before 0, Rack::Cors do
  allow do
    origins Rails.application.config.x.frontend_url
    resource "/api/*",
             headers: :any,
             methods: %i[get post put patch delete options head],
             credentials: true
  end
end
