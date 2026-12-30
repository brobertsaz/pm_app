WickedPdf.configure do |c|
  c.exe_path = Gem.bin_path('wkhtmltopdf-binary', 'wkhtmltopdf')
  c.enable_local_file_access = true
  c.margin = { top: 10, bottom: 10, left: 10, right: 10 }
end
