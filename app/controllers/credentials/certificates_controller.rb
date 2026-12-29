class Credentials::CertificatesController < ApplicationController
  def show
    @certificate = Current.user.journey.certificate

    redirect_to credential_path unless @certificate
  end
end
