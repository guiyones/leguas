class CredentialsController < ApplicationController
  def show
    @journey = Current.user.journey
    @certificate = @journey.certificate
  end
end
