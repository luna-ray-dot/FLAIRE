require 'sinatra/base'
require 'addressable/uri'
require 'open3'

class ReportApp < Sinatra::Base
  set :host_authorization, permitted_hosts: []

  get '/report' do
    name = Addressable::URI.unencode_component(params[:name].to_s)
    halt 400, 'invalid name' if name.include?("\0") || name.start_with?('-') || name.include?('..') || name.start_with?('/')
    out, _status = Open3.capture2('ls', '--', File.join('reports', name))
    out
  end

  get '/health' do
    'ok'
  end
end
