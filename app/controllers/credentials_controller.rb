class CredentialsController < ApplicationController
  def show
    @journey = Current.user.journey
    @finished = World.finished.reverse.map { Current.user.journey(world: it) }
  end
end
