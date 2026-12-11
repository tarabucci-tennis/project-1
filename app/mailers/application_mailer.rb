class ApplicationMailer < ActionMailer::Base
  default from: -> { ENV["SMTP_FROM"].presence || "Your Court Report <courtreport.app@gmail.com>" }
  layout "mailer"
end
