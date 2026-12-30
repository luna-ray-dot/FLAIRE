RSpec.describe ReportApp do
  let(:app) { ReportApp }

  it 'lists the reports' do
    get '/report', name: ''
    expect(last_response.body).to include('may.txt')
  end

  it 'answers' do
    get '/health'
    expect(last_response).to be_ok
  end

  it 'has no other page' do
    get '/nothing'
    expect(last_response.status).to eq(404)
  end
end
