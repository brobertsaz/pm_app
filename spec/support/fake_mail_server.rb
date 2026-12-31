require 'socket'

# A small mail server on this computer, so everything up to it is really run
class FakeMailServer
  attr_reader :mails, :port
  attr_accessor :refuses_sign_in, :refuses_mail, :busy

  def initialize
    @mails = []
    @server = TCPServer.new('127.0.0.1', 0)
    @port = @server.addr[1]
    @thread = Thread.new { loop { serve(@server.accept) } }
    @thread.report_on_exception = false
  end

  def stop
    @thread.kill
    @server.close
  end

  private

  def serve(client)
    say = ->(line) { client.write("#{line}\r\n") }
    say['220 ready']
    while (line = client.gets)
      case line
      when /\AEHLO/ then say["250-localhost\r\n250 AUTH PLAIN"]
      when /\AAUTH PLAIN (\S+)/
        _, username, password = Base64.decode64(::Regexp.last_match(1)).split("\0")
        say[!refuses_sign_in && [username, password] == %w[wobble app-password] ? '235 ok' : '535 no']
      when /\AMAIL/ then say[busy ? '451 later' : '250 ok']
      when /\ARCPT/ then say[refuses_mail ? '550 No such mailbox' : '250 ok']
      when /\ADATA/
        say['354 go on']
        text = +''
        text << line while (line = client.gets) != ".\r\n"
        @mails << Mail.new(text)
        say['250 ok']
      when /\AQUIT/ then break say['221 bye']
      else say['250 ok']
      end
    end
  ensure
    client.close
  end
end

module MailServerHelpers
  def mail_server = @mail_server ||= FakeMailServer.new
  delegate :mails, to: :mail_server

  def connect_mail(**changes)
    MailService.create!(host: '127.0.0.1', port: mail_server.port, username: 'wobble', password: 'app-password', sender: 'wobble@example.com', url: 'http://boards.example.com:3000', **changes)
  end
end

RSpec.configure do |config|
  config.include MailServerHelpers
  config.after { @mail_server&.stop }
end
