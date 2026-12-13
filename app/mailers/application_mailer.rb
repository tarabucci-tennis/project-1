class ApplicationMailer < ActionMailer::Base
  default from: -> { ENV["SMTP_FROM"].presence || "Your Court Report <hello@yourcourtreport.com>" }
  layout "mailer"
end
