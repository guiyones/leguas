class ApplicationMailer < ActionMailer::Base
  default from: ENV.fetch("MAIL_FROM", "Rumo <nao-responda@leguas.localhost>")
  layout "mailer"
end
