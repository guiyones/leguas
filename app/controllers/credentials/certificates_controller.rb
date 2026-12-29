class Credentials::CertificatesController < ApplicationController
  include ChosenPilgrimage

  before_action :set_world

  def show
    @certificate = Current.user.journey(world: @world).certificate

    redirect_to credential_path unless @certificate
  end
end
