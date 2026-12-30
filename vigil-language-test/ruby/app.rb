require 'sinatra'
require 'addressable/uri'

get '/report' do
  name = Addressable::URI.unencode_component(params[:name].to_s)
  system("ls reports/#{name}")
  'ok'
end

get '/report-safe' do
  name = Addressable::URI.unencode_component(params[:name].to_s)
  system('ls', '--', "reports/#{name}")
  'ok'
end

get '/file' do
  name = Addressable::URI.unencode_component(params[:name].to_s)
  File.read("reports/#{name}")
end

get '/file-safe' do
  File.read(File.join('reports', File.basename(params[:name].to_s)))
end
