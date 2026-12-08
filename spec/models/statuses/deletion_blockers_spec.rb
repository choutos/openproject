# frozen_string_literal: true

#-- copyright
# OpenProject is an open source project management software.
# Copyright (C) the OpenProject GmbH
#
# This program is free software; you can redistribute it and/or
# modify it under the terms of the GNU General Public License version 3.
#
# OpenProject is a fork of ChiliProject, which is a fork of Redmine. The copyright follows:
# Copyright (C) 2006-2013 Jean-Philippe Lang
# Copyright (C) 2010-2013 the ChiliProject Team
#
# This program is free software; you can redistribute it and/or
# modify it under the terms of the GNU General Public License
# as published by the Free Software Foundation; either version 2
# of the License, or (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program. If not, see <https://www.gnu.org/licenses/>.
#
# See COPYRIGHT and LICENSE files for more details.
#++

require "spec_helper"

RSpec.describe Statuses::DeletionBlockers do
  subject(:blockers) { described_class.new(status) }

  let(:status) { create(:status) }

  context "for a status nothing uses" do
    it { is_expected.not_to be_any }
  end

  context "for a status only workflow transitions use" do
    before { create(:status_transition, old_status: status) }

    it "does not block, since the transitions go with the status" do
      expect(blockers).not_to be_any
    end
  end

  context "for the global default status" do
    let(:status) { create(:default_status) }

    it { is_expected.to be_any }
    it { is_expected.to be_global_default }
  end

  context "when work packages use it" do
    before { create_list(:work_package, 2, status:) }

    it { is_expected.to be_any }

    it "counts them" do
      expect(blockers.work_package_count).to eq(2)
    end
  end

  context "when work packages use it in active and archived projects" do
    let(:archived) { create(:project, active: false) }

    before do
      create(:work_package, status:)
      create(:work_package, status:, project: archived)
    end

    it "names only the archived projects" do
      expect(blockers.archived_projects).to contain_exactly(archived)
    end
  end

  context "when workflows use it as their default" do
    before { create_list(:named_workflow, 2, default_status: status) }

    it { is_expected.to be_any }

    it "counts them" do
      expect(blockers.default_workflow_count).to eq(2)
    end
  end
end
