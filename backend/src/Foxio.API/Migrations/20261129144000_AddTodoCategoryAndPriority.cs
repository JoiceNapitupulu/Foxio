using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Foxio.API.Migrations
{
    /// <inheritdoc />
    public partial class AddTodoCategoryAndPriority : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<string>(
                name: "Category",
                table: "Todos",
                type: "nvarchar(40)",
                maxLength: 40,
                nullable: false,
                defaultValue: "Umum");

            migrationBuilder.AddColumn<string>(
                name: "Priority",
                table: "Todos",
                type: "nvarchar(16)",
                maxLength: 16,
                nullable: false,
                defaultValue: "Medium");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "Category",
                table: "Todos");

            migrationBuilder.DropColumn(
                name: "Priority",
                table: "Todos");
        }
    }
}
