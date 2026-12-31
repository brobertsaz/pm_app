module SettingsHelper
  def mcp_command(token)
    %(claude mcp add --scope user --transport http #{product_name.parameterize} #{mcp_url} --header "Authorization: Bearer #{token.secret}")
  end
end
