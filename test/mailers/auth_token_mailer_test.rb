require "test_helper"

class AuthTokenMailerTest < ActionMailer::TestCase
  test "envia o código" do
    token = users(:viajante).auth_tokens.create!(expires_at: AuthToken::EXPIRATION.from_now)

    mail = AuthTokenMailer.otp(token)

    assert_equal [ "viajante@leguas.test" ], mail.to
    assert_equal "Seu código para entrar no Rumo", mail.subject
    assert_includes mail.body.to_s, token.code
    assert_includes mail.body.to_s, "entrar no Rumo"
    assert_no_match(/viajante/i, mail.body.to_s)
    assert_equal "Rumo <nao-responda@leguas.localhost>", mail[:from].to_s
  end
end
